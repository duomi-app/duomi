import '../content/content.dart';
import '../state/app_state.dart';

/// Une question à afficher : sa clé de sauvegarde, son texte et une étiquette.
class QuestionSlot {
  QuestionSlot({required this.key, required this.text, required this.label, this.locked = false});
  final String key;
  final String text;
  final String label;
  final bool locked;
}

class TaskSlot {
  TaskSlot({required this.key, required this.title, this.text, this.steps = const []});
  final String key;
  final String title;
  final String? text;
  final List<String> steps;
}

/// Tout ce qu'il y a à faire aujourd'hui.
class TodayPlan {
  TodayPlan({
    required this.mode,
    required this.day,
    this.week,
    this.month,
    required this.question,
    this.bonus,
    this.smallChallenge,
    required this.bigChallenge,
    required this.meeting,
    this.thermometerPeriod,
    this.weekProgress,
    this.finished = false,
  });

  final String mode; // elan | entretien
  final int day;
  final ProgramWeek? week;
  final ProgramMonth? month;
  final QuestionSlot question;
  final QuestionSlot? bonus;
  final TaskSlot? smallChallenge;
  final TaskSlot bigChallenge;
  final TaskSlot meeting;

  /// Non nul quand le thermomètre du couple est à remplir.
  final String? thermometerPeriod;

  /// Mois 2 à 4 : questions de la semaine déjà répondues / total.
  final (int, int)? weekProgress;
  final bool finished;
}

const _families = ['Attentions', 'Nouveauté', 'Tendresse', 'Équipe'];

QuestionSlot entretienQuestion(Content c, AppState s, {String prefix = 'ent'}) {
  final theme = c.entretien.themeFor(s.today.weekday);
  final start = s.programStart == null ? s.today : parseDate(s.programStart!);
  final weekIndex = s.today.difference(start).inDays ~/ 7;
  final q = theme.questions[weekIndex % theme.questions.length];
  return QuestionSlot(
    key: '$prefix/${s.todayKey}',
    text: s.agreeForMe(q.text),
    label: '${theme.emoji} ${theme.title}',
    locked: q.locked,
  );
}

TodayPlan buildToday(Content c, AppState s) {
  final day = s.programDay;
  final period = day ~/ 28;
  final thermo = (day - period * 28) < 7 && s.thermometer['p$period']?.mine == null ? 'p$period' : null;

  if (s.programId == 'elan' && day <= c.elan.totalDays) {
    final week = c.elan.weeks[(day - 1) ~/ 7];
    final month = c.elan.month(week.month);
    final big = TaskSlot(key: 'elan/w${week.number}/defi', title: week.bigChallenge);
    final meeting = TaskSlot(
      key: 'elan/w${week.number}/tat',
      title: week.meeting.title ?? 'Votre tête-à-tête',
      text: week.meeting.text,
      steps: week.meeting.steps,
    );

    if (week.isDaily) {
      final d = week.days[(day - 1) % 7];
      return TodayPlan(
        mode: 'elan',
        day: day,
        week: week,
        month: month,
        question: QuestionSlot(key: 'elan/d$day', text: s.agreeForMe(d.question), label: 'Jour $day'),
        bonus: QuestionSlot(key: 'elan/d$day/bonus', text: s.agreeForMe(d.bonus), label: 'Question bonus'),
        smallChallenge: TaskSlot(key: 'elan/d$day/petit', title: d.smallChallenge),
        bigChallenge: big,
        meeting: meeting,
        thermometerPeriod: thermo,
      );
    }

    // Mois 2 à 4 : la prochaine question de la semaine pas encore répondue.
    final keys = [for (var i = 0; i < week.questions.length; i++) 'elan/w${week.number}/q${i + 1}'];
    final answered = keys.where((k) => s.answers[k]?.mine != null).length;
    // Une question par jour au maximum : celle répondue aujourd'hui reste affichée.
    final todayIdx = keys.indexWhere((k) => s.answers[k]?.at == s.todayKey);
    final idx = todayIdx >= 0 ? todayIdx : keys.indexWhere((k) => s.answers[k]?.mine == null);
    final QuestionSlot question;
    if (idx >= 0) {
      question = QuestionSlot(
        key: keys[idx],
        text: s.agreeForMe(week.questions[idx]),
        label: 'Question ${idx + 1} sur ${keys.length} de la semaine',
      );
    } else {
      question = entretienQuestion(c, s, prefix: 'elan-plus');
    }
    return TodayPlan(
      mode: 'elan',
      day: day,
      week: week,
      month: month,
      question: question,
      bonus: week.bonus == null
          ? null
          : QuestionSlot(key: 'elan/w${week.number}/bonus', text: s.agreeForMe(week.bonus!), label: 'Question bonus de la semaine'),
      bigChallenge: big,
      meeting: meeting,
      thermometerPeriod: thermo,
      weekProgress: (answered, keys.length),
    );
  }

  // Mode Entretien (ou programme terminé).
  final start = s.programStart == null ? s.today : parseDate(s.programStart!);
  final w = s.today.difference(start).inDays ~/ 7;
  final fam = _families[w % 4];
  final familyChallenges = c.entretien.challenges.where((x) => x.family == fam).toList();
  final ch = familyChallenges[(w ~/ 4) % familyChallenges.length];
  final mt = c.entretien.meetings[w % c.entretien.meetings.length];
  return TodayPlan(
    mode: 'entretien',
    day: day,
    question: entretienQuestion(c, s),
    bigChallenge: TaskSlot(key: 'ent/w$w/defi', title: '${ch.emoji} ${ch.title}'),
    meeting: TaskSlot(key: 'ent/w$w/tat', title: mt.title, text: mt.text),
    thermometerPeriod: thermo,
    finished: s.programId == 'elan',
  );
}
