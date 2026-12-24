import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../content/content.dart';
import '../logic/grammar.dart';
import '../logic/scoring.dart';

/// Une réponse à une question, pour les deux partenaires.
class SharedAnswer {
  SharedAnswer({this.mine, this.partner, this.reaction, this.at});
  String? mine;
  String? partner;
  String? reaction; // ma réaction à la réponse de l'autre
  String? at; // date (aaaa-mm-jj) de ma réponse
  String? question; // texte de la question, pour l'historique

  bool get bothAnswered => mine != null && partner != null;

  Map<String, dynamic> toJson() => {'m': mine, 'p': partner, 'r': reaction, 'at': at, 'q': question};
  factory SharedAnswer.fromJson(Map<String, dynamic> j) =>
      SharedAnswer(mine: j['m'], partner: j['p'], reaction: j['r'], at: j['at'])..question = j['q'];
}

class Pair<T> {
  Pair({this.mine, this.partner});
  T? mine;
  T? partner;
  Map<String, dynamic> toJson() => {'m': mine, 'p': partner};
}

String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseDate(String s) => DateTime.parse(s);

/// L'état complet de l'appli, sauvegardé sur le téléphone.
///
/// Version 1 « démo » : tout est stocké localement, et le partenaire est simulé
/// (il répond tout seul quelques secondes après vous). La version en ligne
/// remplacera la simulation par une vraie synchronisation entre les deux téléphones.
/// Ce que l'appli envoie au serveur quand quelque chose change (voir lib/sync/sync.dart).
abstract class SyncHooks {
  void answered(String key);
  void weatherSet(String date, int level);
  void thermometerSet(String period, int note);
  void doneToggled(String key, bool done);
  void meetingPlanned(String key, String date);
  void programStarted(String id, String start);
  void quizDone(QuizSummary summary);
}

class AppState extends ChangeNotifier {
  static const _storageKey = 'duomi_state_v1';
  /// Démo : le partenaire est simulé. Faux dès que l'appli est reliée au serveur.
  static bool demoMode = true;

  /// Le lien avec le serveur (null en démo).
  SyncHooks? sync;

  SharedPreferences? _prefs;

  // Profil
  String myName = '';
  Pronoun myPronoun = Pronoun.il;
  String partnerName = '';
  Pronoun partnerPronoun = Pronoun.elle;

  // Couple
  String? relationshipStart; // aaaa-mm
  bool hasKids = false;
  String? youngestAge; // '<1', '1-3', '3-10', '>10'
  bool pregnant = false;
  String recentEvent = 'aucun'; // aucun | infidelite | demenagement | deuil | emploi
  String inviteCode = '';
  bool partnerJoined = false;

  // Parcours d'inscription
  bool onboardingDone = false;

  // Questionnaire
  Map<String, int?> myQuestionnaire = {};
  QuizSummary? partnerSummary; // résumé du questionnaire du partenaire
  bool resultSeen = false; // le profil de couple a-t-il été affiché ?
  String? coupleId; // identifiant du couple sur le serveur
  Set<String> partnerAnswered = {}; // questions auxquelles le partenaire a répondu
  String myPriorityText = '';
  bool sharePriority = false;
  Map<String, String> mySafety = {}; // jamais partagé
  String? questionnaireDate;

  // Programme
  String? programId; // elan | entretien
  String? programStart;
  int dayOffset = 0; // démo : avancer dans le temps

  // Quotidien
  Map<String, SharedAnswer> answers = {};
  Map<String, Pair<int>> weather = {}; // date → 0 soleil … 3 orage
  Map<String, Pair<int>> thermometer = {}; // période → note 1–10
  Set<String> done = {}; // défis et tête-à-tête cochés
  Map<String, String> meetingPlans = {}; // clé → date prévue
  List<Map<String, String>> journal = [];
  String? journalPin;
  bool format10 = false;

  // Jeu « Le premier mois » (les réponses passent par [answers], avec des clés « pm/… »)
  String? gameStart; // aaaa-mm-jj : premier jour du jeu
  String? gameFaith; // aucune | culturelle | importante | centrale | nsp — reste sur le téléphone
  bool gamePudeur = false;

  // ------------------------------------------------------------ dates

  DateTime get today {
    final n = DateTime.now().add(Duration(days: dayOffset));
    return DateTime(n.year, n.month, n.day);
  }

  String get todayKey => dateKey(today);

  /// Jour du programme en cours (1 = premier jour).
  int get programDay {
    if (programStart == null) return 1;
    return today.difference(parseDate(programStart!)).inDays + 1;
  }

  bool get babyUnder1 => hasKids && youngestAge == '<1';

  // ------------------------------------------------------------ chargement

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_storageKey);
    if (raw == null) return;
    final j = jsonDecode(raw) as Map<String, dynamic>;
    myName = j['myName'] ?? '';
    myPronoun = Pronoun.values.byName(j['myPronoun'] ?? 'il');
    partnerName = j['partnerName'] ?? '';
    partnerPronoun = Pronoun.values.byName(j['partnerPronoun'] ?? 'elle');
    relationshipStart = j['relationshipStart'];
    hasKids = j['hasKids'] ?? false;
    youngestAge = j['youngestAge'];
    pregnant = j['pregnant'] ?? false;
    recentEvent = j['recentEvent'] ?? 'aucun';
    inviteCode = j['inviteCode'] ?? '';
    partnerJoined = j['partnerJoined'] ?? false;
    onboardingDone = j['onboardingDone'] ?? false;
    myQuestionnaire = Map<String, int?>.from(j['myQuestionnaire'] ?? {});
    partnerSummary = j['partnerSummary'] == null ? null : QuizSummary.fromJson(Map<String, dynamic>.from(j['partnerSummary']));
    resultSeen = j['resultSeen'] ?? false;
    coupleId = j['coupleId'];
    partnerAnswered = Set<String>.from(j['partnerAnswered'] ?? []);
    myPriorityText = j['myPriorityText'] ?? '';
    sharePriority = j['sharePriority'] ?? false;
    mySafety = Map<String, String>.from(j['mySafety'] ?? {});
    questionnaireDate = j['questionnaireDate'];
    programId = j['programId'];
    programStart = j['programStart'];
    dayOffset = j['dayOffset'] ?? 0;
    answers = {
      for (final e in (j['answers'] as Map<String, dynamic>? ?? {}).entries)
        e.key: SharedAnswer.fromJson(e.value),
    };
    Map<String, Pair<int>> pairs(dynamic m) => {
          for (final e in (m as Map<String, dynamic>? ?? {}).entries)
            e.key: Pair<int>(mine: e.value['m'], partner: e.value['p']),
        };
    weather = pairs(j['weather']);
    thermometer = pairs(j['thermometer']);
    done = Set<String>.from(j['done'] ?? []);
    meetingPlans = Map<String, String>.from(j['meetingPlans'] ?? {});
    journal = [for (final e in (j['journal'] ?? [])) Map<String, String>.from(e)];
    journalPin = j['journalPin'];
    format10 = j['format10'] ?? false;
    gameStart = j['gameStart'];
    gameFaith = j['gameFaith'];
    gamePudeur = j['gamePudeur'] ?? false;
  }

  Future<void> _save() async {
    final j = {
      'myName': myName,
      'myPronoun': myPronoun.name,
      'partnerName': partnerName,
      'partnerPronoun': partnerPronoun.name,
      'relationshipStart': relationshipStart,
      'hasKids': hasKids,
      'youngestAge': youngestAge,
      'pregnant': pregnant,
      'recentEvent': recentEvent,
      'inviteCode': inviteCode,
      'partnerJoined': partnerJoined,
      'onboardingDone': onboardingDone,
      'myQuestionnaire': myQuestionnaire,
      'partnerSummary': partnerSummary?.toJson(),
      'resultSeen': resultSeen,
      'coupleId': coupleId,
      'partnerAnswered': partnerAnswered.toList(),
      'myPriorityText': myPriorityText,
      'sharePriority': sharePriority,
      'mySafety': mySafety,
      'questionnaireDate': questionnaireDate,
      'programId': programId,
      'programStart': programStart,
      'dayOffset': dayOffset,
      'answers': {for (final e in answers.entries) e.key: e.value.toJson()},
      'weather': {for (final e in weather.entries) e.key: e.value.toJson()},
      'thermometer': {for (final e in thermometer.entries) e.key: e.value.toJson()},
      'done': done.toList(),
      'meetingPlans': meetingPlans,
      'journal': journal,
      'journalPin': journalPin,
      'format10': format10,
      'gameStart': gameStart,
      'gameFaith': gameFaith,
      'gamePudeur': gamePudeur,
    };
    await _prefs?.setString(_storageKey, jsonEncode(j));
  }

  void update(void Function(AppState s) change) {
    change(this);
    notifyListeners();
    _save();
  }

  // ------------------------------------------------------------ accords

  String agreeForMe(String text) => agree(text, reader: myPronoun, partner: partnerPronoun);

  // ------------------------------------------------------------ inscription

  String ensureInviteCode() {
    if (inviteCode.isEmpty) {
      const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
      final r = Random.secure();
      inviteCode = List.generate(6, (_) => chars[r.nextInt(chars.length)]).join();
      _save();
    }
    return inviteCode;
  }

  /// Démo : le partenaire remplit son questionnaire avec des réponses plausibles.
  void simulatePartnerQuestionnaire(Questionnaire q) {
    final r = Random(inviteCode.hashCode);
    partnerSummary = summarize(q, {for (final i in q.allItems) i.id: 2 + r.nextInt(3)});
    partnerJoined = true;
  }

  // ------------------------------------------------------------ réponses

  static const _demoReplies = [
    "Quand on a ri pour rien dans la cuisine l'autre soir. J'aimerais qu'on le refasse plus souvent.",
    "Honnêtement ? Ta façon de me regarder quand tu crois que je ne vois pas.",
    "Je crois que j'ai besoin qu'on se pose un peu plus, juste tous les deux.",
    "Notre premier voyage. J'y repense souvent, ces derniers temps.",
    "Ton rire. Il me fait du bien même les jours difficiles.",
    "Je n'y avais jamais pensé… je dirais : nos dimanches matin.",
    "Ça me touche que tu poses la question. On en parle ce soir, en vrai ?",
    "Un petit moment rien qu'à nous, sans téléphone. Ça me manque.",
  ];

  void answer(String key, String question, String text) {
    update((s) {
      final a = answers.putIfAbsent(key, () => SharedAnswer());
      a.mine = text.trim();
      a.at = todayKey;
      a.question = question;
    });
    sync?.answered(key);
    if (demoMode && answers[key]!.partner == null) {
      Timer(const Duration(seconds: 3), () {
        update((s) {
          answers[key]!.partner = key.endsWith('/v')
              ? (key.hashCode.isEven ? 'A' : 'B')
              : key.startsWith('pm/meta/')
                  ? (key.endsWith('pudeur') ? 'non' : 'oui')
                  : _demoReplies[key.hashCode.abs() % _demoReplies.length];
        });
      });
    }
  }

  void react(String key, String emoji) => update((s) => answers[key]?.reaction = emoji);

  void setWeather(int level) {
    update((s) {
      final w = weather.putIfAbsent(todayKey, () => Pair<int>());
      w.mine = level;
      if (demoMode) w.partner ??= Random(todayKey.hashCode).nextInt(3);
    });
    sync?.weatherSet(todayKey, level);
  }

  void setThermometer(String period, int note) {
    update((s) {
      final t = thermometer.putIfAbsent(period, () => Pair<int>());
      t.mine = note;
      if (demoMode) t.partner ??= (note + Random(period.hashCode).nextInt(3) - 1).clamp(1, 10);
    });
    sync?.thermometerSet(period, note);
  }

  void toggleDone(String key) {
    final nowDone = !done.contains(key);
    update((s) => nowDone ? done.add(key) : done.remove(key));
    sync?.doneToggled(key, nowDone);
  }

  void planMeeting(String key, String date) {
    update((s) => meetingPlans[key] = date);
    sync?.meetingPlanned(key, date);
  }

  /// Mon questionnaire est terminé : on envoie le résumé (jamais les réponses une par une).
  void quizFinished(Questionnaire q) {
    resultSeen = false;
    if (demoMode) {
      simulatePartnerQuestionnaire(q);
    } else {
      sync?.quizDone(summarize(q, myQuestionnaire));
    }
    notifyListeners();
    _save();
  }

  /// Nombre de jours d'affilée où vous avez répondu tous les deux.
  int get streak {
    final days = <String>{
      for (final a in answers.values)
        if (a.bothAnswered && a.at != null) a.at!,
    };
    var count = 0;
    var d = today;
    if (!days.contains(dateKey(d))) d = d.subtract(const Duration(days: 1));
    while (days.contains(dateKey(d))) {
      count++;
      d = d.subtract(const Duration(days: 1));
    }
    return count;
  }

  // ------------------------------------------------------------ programme

  void startProgram(String id) {
    update((s) {
      programId = id;
      programStart = todayKey;
      onboardingDone = true;
      resultSeen = true;
    });
    sync?.programStarted(id, programStart!);
  }

  // ------------------------------------------------------------ démo

  void advanceDays(int n) => update((s) => dayOffset += n);

  Future<void> resetAll() async {
    await _prefs?.remove(_storageKey);
    final fresh = AppState();
    myName = fresh.myName;
    partnerName = fresh.partnerName;
    onboardingDone = false;
    myQuestionnaire = {};
    partnerSummary = null;
    resultSeen = false;
    coupleId = null;
    partnerAnswered = {};
    mySafety = {};
    questionnaireDate = null;
    programId = null;
    programStart = null;
    dayOffset = 0;
    answers = {};
    weather = {};
    thermometer = {};
    done = {};
    meetingPlans = {};
    journal = [];
    journalPin = null;
    inviteCode = '';
    partnerJoined = false;
    relationshipStart = null;
    hasKids = false;
    youngestAge = null;
    pregnant = false;
    recentEvent = 'aucun';
    myPriorityText = '';
    sharePriority = false;
    gameStart = null;
    gameFaith = null;
    gamePudeur = false;
    notifyListeners();
  }
}

/// Jour du jeu « Le premier mois » (1 à 30, ou plus une fois le mois fini).
extension GameDay on AppState {
  int get gameDay => gameStart == null ? 1 : today.difference(parseDate(gameStart!)).inDays + 1;
}
