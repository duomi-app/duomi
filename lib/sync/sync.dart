import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../logic/grammar.dart';
import '../logic/scoring.dart';
import '../state/app_state.dart';
import 'firebase_options.dart';

/// Relie les deux téléphones d'un couple via Firestore.
///
/// Organisation des données (voir aussi firestore.rules) :
///   couples/{code}                      membres, prénoms, infos du couple, programme, défis faits
///   couples/{code}/open/{uid}__{id}     « a répondu », météo : visibles par les deux
///   couples/{code}/private/{id}/by/{uid} réponses, thermomètre, résumé du questionnaire :
///                                        lisibles par l'autre SEULEMENT s'il a lui-même répondu
/// Les réponses de sécurité et le journal privé ne quittent jamais le téléphone.
class Sync implements SyncHooks {
  Sync._(this.state, this.db, this.auth);

  final AppState state;
  final FirebaseFirestore db;
  final FirebaseAuth auth;

  static Sync? instance;

  StreamSubscription? _coupleSub;
  StreamSubscription? _openSub;
  String? _partnerUid;
  final Map<String, String> _partnerMarks = {}; // id privé → date du marqueur du partenaire
  final Map<String, String> _fetched = {}; // id privé → date du marqueur déjà récupéré

  String get uid => auth.currentUser!.uid;

  /// Démarre la connexion (null si Firebase n'est pas encore configuré : mode démo).
  static Future<Sync?> init(AppState state) async {
    if (!firebaseReady) return null;
    await Firebase.initializeApp(options: firebaseOptions);
    final db = FirebaseFirestore.instance;
    final auth = FirebaseAuth.instance;
    if (useEmulator) {
      await auth.useAuthEmulator('localhost', 9099);
      db.useFirestoreEmulator('localhost', 8080);
    }
    await auth.authStateChanges().first;
    if (auth.currentUser == null) await auth.signInAnonymously();
    final s = Sync._(state, db, auth);
    AppState.demoMode = false;
    state.sync = s;
    instance = s;
    if (state.coupleId != null) s._listen();
    return s;
  }

  // ------------------------------------------------------------ chemins

  CollectionReference<Map<String, dynamic>> get _couples => db.collection('couples');
  DocumentReference<Map<String, dynamic>> get _couple => _couples.doc(state.coupleId);
  DocumentReference<Map<String, dynamic>> _private(String id, String who) =>
      _couple.collection('private').doc(id).collection('by').doc(who);
  DocumentReference<Map<String, dynamic>> _open(String id) => _couple.collection('open').doc('${uid}__$id');

  static String answerId(String key) => 'a|${key.replaceAll('/', '|')}';
  static String thermoId(String period) => 't|$period';
  static const quizId = 'quiz';

  String _now() => DateTime.now().toUtc().toIso8601String();

  // ------------------------------------------------------------ créer / rejoindre

  Map<String, dynamic> _myProfile() => {'name': state.myName, 'pronoun': state.myPronoun.name};

  /// Celui qui invite crée le couple ; l'identifiant est le code d'invitation.
  Future<void> createCouple() async {
    for (var attempt = 0; attempt < 4; attempt++) {
      final code = state.ensureInviteCode();
      try {
        await _couples.doc(code).set({
          'members': [uid],
          'createdBy': uid,
          'createdAt': FieldValue.serverTimestamp(),
          'profiles': {uid: _myProfile()},
          'invitee': {'name': state.partnerName, 'pronoun': state.partnerPronoun.name},
          'info': {
            'relationshipStart': state.relationshipStart,
            'hasKids': state.hasKids,
            'youngestAge': state.youngestAge,
            'pregnant': state.pregnant,
            'recentEvent': state.recentEvent,
          },
          'done': <String>[],
          'meetingPlans': <String, String>{},
        });
        state.update((s) => s.coupleId = code);
        _listen();
        return;
      } on FirebaseException catch (e) {
        // Code déjà pris par un autre couple : on en tire un nouveau.
        if (e.code != 'permission-denied') rethrow;
        state.inviteCode = '';
      }
    }
    throw Exception('Impossible de créer le couple');
  }

  /// Celui qui reçoit le code rejoint le couple. Renvoie un message d'erreur, ou null si c'est bon.
  Future<String?> joinCouple(String rawCode) async {
    final code = rawCode.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (code.length != 6) return 'Le code doit faire 6 caractères.';
    final ref = _couples.doc(code);
    try {
      await ref.update({
        'members': FieldValue.arrayUnion([uid]),
        'profiles.$uid': _myProfile(),
      });
    } on FirebaseException catch (e) {
      if (e.code == 'not-found' || e.code == 'permission-denied') {
        return "Ce code ne fonctionne pas. Vérifie-le, ou demande un nouveau code à ton partenaire "
            '(un code est valable 7 jours et ne sert qu\'une fois).';
      }
      return 'Connexion impossible pour le moment. Réessaie dans un instant.';
    }
    final snap = await ref.get();
    state.update((s) {
      s.coupleId = code;
      s.inviteCode = code;
      _applyCouple(snap.data()!);
    });
    _listen();
    return null;
  }

  // ------------------------------------------------------------ écouter le partenaire

  void _listen() {
    _coupleSub?.cancel();
    _openSub?.cancel();
    _coupleSub = _couple.snapshots().listen(
      (snap) {
        final d = snap.data();
        if (d != null) state.update((s) => _applyCouple(d));
        _fetchPending();
      },
      onError: (Object e) => debugPrint('sync couple: $e'),
    );
    _openSub = _couple.collection('open').snapshots().listen(
      (snap) {
        state.update((s) {
          for (final doc in snap.docs) {
            final d = doc.data();
            if (d['uid'] == uid) continue;
            _partnerUid ??= d['uid'] as String?;
            switch (d['kind']) {
              case 'weather':
                s.weather.putIfAbsent(d['key'] as String, () => Pair<int>()).partner = (d['value'] as num).toInt();
              case 'answered':
                s.partnerAnswered.add(d['key'] as String);
                _partnerMarks[answerId(d['key'] as String)] = d['at'] as String;
              case 'thermo':
                _partnerMarks[thermoId(d['key'] as String)] = d['at'] as String;
              case 'quiz':
                _partnerMarks[quizId] = d['at'] as String;
            }
          }
        });
        _fetchPending();
      },
      onError: (Object e) => debugPrint('sync open: $e'),
    );
  }

  void _applyCouple(Map<String, dynamic> d) {
    final s = state;
    final members = List<String>.from(d['members'] ?? []);
    final others = members.where((m) => m != uid);
    if (others.isNotEmpty) _partnerUid = others.first;
    s.partnerJoined = members.length >= 2;
    final profiles = Map<String, dynamic>.from(d['profiles'] ?? {});
    final p = _partnerUid == null ? null : profiles[_partnerUid];
    if (p != null) {
      s.partnerName = p['name'] ?? s.partnerName;
      s.partnerPronoun = Pronoun.values.byName(p['pronoun'] ?? s.partnerPronoun.name);
    }
    final info = Map<String, dynamic>.from(d['info'] ?? {});
    if (info.isNotEmpty) {
      s.relationshipStart = info['relationshipStart'];
      s.hasKids = info['hasKids'] ?? false;
      s.youngestAge = info['youngestAge'];
      s.pregnant = info['pregnant'] ?? false;
      s.recentEvent = info['recentEvent'] ?? 'aucun';
    }
    final program = d['program'];
    if (program != null) {
      s.programId = program['id'];
      s.programStart = program['start'];
    }
    s.done = Set<String>.from(d['done'] ?? []);
    s.meetingPlans = Map<String, String>.from(d['meetingPlans'] ?? {});
  }

  /// Récupère les réponses du partenaire dès que j'ai le droit de les lire (j'ai répondu moi aussi).
  Future<void> _fetchPending() async {
    final partner = _partnerUid;
    if (partner == null || state.coupleId == null) return;
    for (final e in Map.of(_partnerMarks).entries) {
      final id = e.key;
      if (_fetched[id] == e.value || !_iAnswered(id)) continue;
      _fetched[id] = e.value;
      try {
        final snap = await _private(id, partner).get();
        final d = snap.data();
        if (d == null) continue;
        state.update((s) {
          if (id == quizId) {
            s.partnerSummary = QuizSummary.fromJson(Map<String, dynamic>.from(d['summary']));
          } else if (id.startsWith('t|')) {
            s.thermometer.putIfAbsent(id.substring(2), () => Pair<int>()).partner = (d['value'] as num).toInt();
          } else {
            final a = s.answers.putIfAbsent(d['key'] as String, () => SharedAnswer());
            a.partner = d['text'] as String?;
            a.question ??= d['question'] as String?;
          }
        });
      } on FirebaseException catch (err) {
        _fetched.remove(id);
        debugPrint('sync fetch $id: $err');
      }
    }
  }

  bool _iAnswered(String id) {
    if (id == quizId) return state.myQuestionnaire.isNotEmpty;
    if (id.startsWith('t|')) return state.thermometer[id.substring(2)]?.mine != null;
    return state.answers.entries.any((e) => answerId(e.key) == id && e.value.mine != null);
  }

  // ------------------------------------------------------------ envoyer mes actions

  Future<void> _write(String id, Map<String, dynamic> private, Map<String, dynamic> open) async {
    if (state.coupleId == null) return;
    try {
      final at = _now();
      await _private(id, uid).set({...private, 'at': at});
      await _open(id).set({...open, 'uid': uid, 'at': at});
      _fetchPending();
    } on FirebaseException catch (e) {
      debugPrint('sync write $id: $e');
    }
  }

  @override
  void answered(String key) {
    final a = state.answers[key]!;
    _write(answerId(key), {'key': key, 'text': a.mine, 'question': a.question}, {'kind': 'answered', 'key': key});
  }

  @override
  void thermometerSet(String period, int note) =>
      _write(thermoId(period), {'value': note}, {'kind': 'thermo', 'key': period});

  @override
  void quizDone(QuizSummary summary) => _write(quizId, {'summary': summary.toJson()}, {'kind': 'quiz', 'key': quizId});

  @override
  void weatherSet(String date, int level) {
    if (state.coupleId == null) return;
    _open('w|$date')
        .set({'uid': uid, 'kind': 'weather', 'key': date, 'value': level, 'at': _now()})
        .catchError((Object e) => debugPrint('sync weather: $e'));
  }

  Future<void> _updateCouple(Map<Object, Object?> data) async {
    if (state.coupleId == null) return;
    try {
      await _couple.update(data);
    } on FirebaseException catch (e) {
      debugPrint('sync couple update: $e');
    }
  }

  @override
  void doneToggled(String key, bool done) => _updateCouple({
        'done': done ? FieldValue.arrayUnion([key]) : FieldValue.arrayRemove([key]),
      });

  @override
  void meetingPlanned(String key, String date) => _updateCouple({FieldPath(['meetingPlans', key]): date});

  @override
  void programStarted(String id, String start) => _updateCouple({
        'program': {'id': id, 'start': start},
      });
}
