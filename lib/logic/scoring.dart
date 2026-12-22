import '../content/content.dart';

/// Calcul du profil de couple, tel que décrit dans le document
/// « Questionnaire de départ » : scores par domaine, écarts, priorités, profils types.

enum Level { green, yellow, red }

Level levelOf(double score) => score >= 70
    ? Level.green
    : score >= 45
        ? Level.yellow
        : Level.red;

/// Réponses d'une personne : id de l'affirmation → note de 1 à 5, ou null si « je préfère ne pas répondre ».
typedef Answers = Map<String, int?>;

/// Score d'un domaine sur 100, ou null si aucune réponse.
double? domainScore(QDomain d, Answers a) {
  final notes = <int>[];
  for (final item in d.items) {
    final n = a[item.id];
    if (n == null) continue;
    notes.add(item.reversed ? 6 - n : n);
  }
  if (notes.isEmpty) return null;
  final avg = notes.reduce((x, y) => x + y) / notes.length;
  return (avg - 1) / 4 * 100;
}

/// Ce qui est partagé avec le partenaire : un score par domaine et les quelques
/// affirmations dont les profils ont besoin. Jamais les 32 réponses une par une.
class QuizSummary {
  QuizSummary({required this.domains, required this.keys});
  final Map<String, double?> domains;
  final Map<String, int?> keys;

  static const keyItems = ['C1', 'F2', 'F4', 'G2', 'H1'];

  Map<String, dynamic> toJson() => {'d': domains, 'k': keys};
  factory QuizSummary.fromJson(Map<String, dynamic> j) => QuizSummary(
        domains: {for (final e in (j['d'] as Map? ?? {}).entries) e.key as String: (e.value as num?)?.toDouble()},
        keys: {for (final e in (j['k'] as Map? ?? {}).entries) e.key as String: (e.value as num?)?.toInt()},
      );
  static final empty = QuizSummary(domains: {}, keys: {});
}

QuizSummary summarize(Questionnaire q, Answers a) => QuizSummary(
      domains: {for (final d in q.domains) d.id: domainScore(d, a)},
      keys: {for (final id in QuizSummary.keyItems) id: a[id]},
    );

class DomainResult {
  DomainResult({required this.domain, required this.mine, required this.partner});
  final QDomain domain;
  final double? mine;
  final double? partner;

  double? get average {
    final v = [mine, partner].whereType<double>().toList();
    return v.isEmpty ? null : v.reduce((a, b) => a + b) / v.length;
  }

  double get gap => (mine != null && partner != null) ? (mine! - partner!).abs() : 0;
  Level? get level => average == null ? null : levelOf(average!);
  double get priority => average == null ? -1 : (100 - average!) + gap / 2;
}

class CoupleProfile {
  CoupleProfile({required this.id, required this.emoji, required this.title, required this.explanation});
  final String id;
  final String emoji;
  final String title;
  final String explanation;
}

class CoupleResult {
  CoupleResult({required this.domains, required this.profiles, required this.priorities, required this.strengths});
  final List<DomainResult> domains;
  final List<CoupleProfile> profiles;
  final List<DomainResult> priorities;
  final List<DomainResult> strengths;

  DomainResult domain(String id) => domains.firstWhere((d) => d.domain.id == id);
  int get redCount => domains.where((d) => d.level == Level.red).length;
}

const _profiles = {
  'cercle': (
    '🔄',
    'Le cercle épuisement–rejet',
    "L'un de vous porte beaucoup et n'a plus d'énergie pour le couple. L'autre se sent mis de côté et n'ose plus s'approcher. "
        "Chacun s'éloigne un peu pour se protéger… et l'autre le ressent comme un manque d'amour. Bonne nouvelle : vous voulez sûrement la même chose."
  ),
  'partage': (
    '⚖️',
    'Deux visions du partage',
    "Vous avez tous les deux l'impression de penser à presque tout. Chacun voit surtout ce qu'il fait lui-même : il est temps de mettre les tâches sur la table, ensemble."
  ),
  'malAime': (
    '🙈',
    'Un seul se sent mal aimé',
    "L'un de vous se sent aimé, l'autre beaucoup moins. L'amour est là, mais il n'arrive pas toujours à destination."
  ),
  'parents': (
    '👶',
    "Parents avant d'être un couple",
    "Votre couple a un peu disparu derrière la famille. Il est temps de recréer des moments rien qu'à vous deux."
  ),
  'routine': (
    '🌫️',
    'La routine silencieuse',
    "Pas de grosse dispute, mais plus grand-chose à se dire. La flamme s'est mise en veille : elle ne demande qu'à être rallumée."
  ),
  'rancunes': (
    '🪨',
    'Le mur des rancunes',
    "De vieilles blessures n'ont jamais été vraiment réparées. Les dire, calmement, vous aidera à avancer."
  ),
  'desir': (
    '💋',
    'Désir en décalage',
    "L'envie n'est pas au même niveau entre vous en ce moment. C'est fréquent, et ça se parle, sans pression ni reproche."
  ),
  'nonDits': (
    '🤐',
    'Les non-dits',
    "Des choses importantes restent coincées. Duomi vous propose un cadre sûr pour les dire."
  ),
  'sante': (
    '🌱',
    'Couple en bonne santé',
    "Tout va bien entre vous : continuez à entretenir ce que vous avez construit. 🥂"
  ),
};

CoupleProfile _profile(String id) {
  final p = _profiles[id]!;
  return CoupleProfile(id: id, emoji: p.$1, title: p.$2, explanation: p.$3);
}

CoupleResult computeResult(Questionnaire q, QuizSummary me, QuizSummary other, {required bool hasKids}) {
  final mine = me.keys, partner = other.keys;
  final domains = [
    for (final d in q.domains) DomainResult(domain: d, mine: me.domains[d.id], partner: other.domains[d.id]),
  ];
  DomainResult dom(String id) => domains.firstWhere((d) => d.domain.id == id);
  Level? lv(double? s) => s == null ? null : levelOf(s);
  bool red(double? s) => lv(s) == Level.red;
  bool notGreen(double? s) => s != null && lv(s) != Level.green;

  final a = dom('A'), b = dom('B'), c = dom('C'), d = dom('D'), e = dom('E'), f = dom('F'), g = dom('G');
  final ids = <String>[];

  bool cercle(double? cMe, double? eMe, double? bOther, int? h1Other) =>
      red(cMe) && red(eMe) && (red(bOther) || (h1Other ?? 0) >= 4);
  if (cercle(c.mine, e.mine, b.partner, partner['H1']) || cercle(c.partner, e.partner, b.mine, mine['H1'])) {
    ids.add('cercle');
  }
  if ((mine['C1'] ?? 0) >= 4 && (partner['C1'] ?? 0) >= 4) ids.add('partage');
  if (a.gap >= 25 && (red(a.mine) || red(a.partner))) ids.add('malAime');
  if (hasKids && red(d.mine) && red(d.partner)) ids.add('parents');
  if (notGreen(d.mine) && notGreen(d.partner) && notGreen(f.mine) && notGreen(f.partner) &&
      lv(g.mine) == Level.green && lv(g.partner) == Level.green) {
    ids.add('routine');
  }
  if (red(g.mine) || red(g.partner) || ((mine['G2'] ?? 0) >= 4 && (partner['G2'] ?? 0) >= 4)) ids.add('rancunes');
  if (mine['H1'] != null && partner['H1'] != null && (mine['H1']! - partner['H1']!).abs() >= 2) ids.add('desir');
  if ([mine['F4'], mine['F2'], partner['F4'], partner['F2']].any((n) => (n ?? 0) >= 4)) ids.add('nonDits');
  final allGreen = domains.every((x) =>
      (x.mine == null || lv(x.mine) == Level.green) && (x.partner == null || lv(x.partner) == Level.green));
  if (allGreen) ids.add('sante');

  final ranked = [...domains.where((x) => x.average != null)]..sort((x, y) => y.priority.compareTo(x.priority));
  final priorities = allGreen ? <DomainResult>[] : ranked.where((x) => x.level != Level.green).take(3).toList();
  final strengths = domains.where((x) => x.level == Level.green).toList();

  return CoupleResult(
    domains: domains,
    profiles: [for (final id in ids) _profile(id)],
    priorities: priorities,
    strengths: strengths,
  );
}

/// Une première question à se poser le soir même, selon la priorité n° 1.
const tonightQuestion = {
  'A': "Qu'est-ce qui te ferait te sentir un peu plus aimé, cette semaine ?",
  'B': "Quel geste de ma part te ferait sentir que je te choisis ?",
  'C': "Qu'est-ce que je pourrais prendre en charge, entièrement, cette semaine ?",
  'D': "Quel petit moment rien qu'à nous pourrait-on se garder cette semaine ?",
  'E': "Qu'est-ce qui t'aiderait à avoir un peu plus d'énergie pour nous ?",
  'F': "Y a-t-il quelque chose que tu aimerais me dire, et que tu n'as pas encore dit ?",
  'G': "Qu'est-ce qui t'aiderait à te sentir plus apaisé entre nous ?",
  'H': "Quel geste tendre te ferait du bien, sans rien attendre d'autre ?",
};

// ---------------------------------------------------------------- Sécurité

enum SafetyOutcome { none, health, vigilance, violence, immediate }

/// Réponses : id → 'oui' | 'parfois' | 'non'. Le résultat le plus grave l'emporte.
SafetyOutcome safetyOutcome(Map<String, String> answers, {int? e4}) {
  bool yes(String id) => answers[id] == 'oui' || answers[id] == 'parfois';
  if (yes('S5')) return SafetyOutcome.immediate;
  if (yes('S1') || yes('S2') || yes('S3')) return SafetyOutcome.violence;
  if (yes('S4')) return SafetyOutcome.vigilance;
  if (yes('S6') || e4 == 5) return SafetyOutcome.health;
  return SafetyOutcome.none;
}

// ---------------------------------------------------------------- Programme conseillé

class Recommendation {
  Recommendation({required this.programId, required this.title, required this.reason, required this.available});
  final String programId; // elan | entretien | postpartum | infidelite | premiers
  final String title;
  final String reason;
  final bool available;
}

Recommendation recommend(CoupleResult r,
    {required bool safetyRed, required bool recentInfidelity, required bool babyOrPregnancy, required bool together1Year}) {
  if (safetyRed) {
    return Recommendation(
      programId: 'entretien',
      title: 'Mode Entretien, en douceur',
      reason: 'Des questions légères au quotidien, à votre rythme.',
      available: true,
    );
  }
  if (recentInfidelity) {
    return Recommendation(
      programId: 'infidelite',
      title: 'Reconstruire',
      reason: "Un parcours de 9 mois pour traverser une infidélité, à deux.",
      available: false,
    );
  }
  if (babyOrPregnancy) {
    return Recommendation(
      programId: 'postpartum',
      title: 'Rester deux en devenant trois',
      reason: "Un parcours de 12 mois pour garder votre couple vivant avec l'arrivée du bébé.",
      available: false,
    );
  }
  if (together1Year) {
    return Recommendation(
      programId: 'premiers',
      title: 'Premiers chapitres',
      reason: 'Un parcours de 3 mois pour bien vous découvrir.',
      available: false,
    );
  }
  final ids = r.profiles.map((p) => p.id).toSet();
  if (ids.contains('sante')) {
    return Recommendation(
      programId: 'entretien',
      title: 'Mode Entretien',
      reason: 'Votre couple va bien : 5 minutes par jour pour que ça dure.',
      available: true,
    );
  }
  final strong = r.redCount >= 2 || ids.intersection({'cercle', 'malAime', 'routine'}).isNotEmpty;
  return Recommendation(
    programId: 'elan',
    title: "Retrouver l'élan",
    reason: strong
        ? "Un parcours de 4 mois pour sortir de la routine et vous sentir aimés à nouveau."
        : "Un parcours de 4 mois, en version douce, pour raviver ce qui s'est endormi.",
    available: true,
  );
}
