import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// Tout le contenu éditorial de Duomi, chargé depuis assets/content/*.json.
/// Ces fichiers sont générés depuis les documents de programme par tool/build_content.py.
class Content {
  Content({required this.elan, required this.entretien, required this.questionnaire, required this.game});

  final Program elan;
  final EntretienBank entretien;
  final Questionnaire questionnaire;
  final GameContent game;

  static Future<Content> load() async {
    Future<Map<String, dynamic>> read(String name) async =>
        jsonDecode(await rootBundle.loadString('assets/content/$name')) as Map<String, dynamic>;
    return Content(
      elan: Program.fromJson(await read('program_elan.json')),
      entretien: EntretienBank.fromJson(await read('entretien.json')),
      questionnaire: Questionnaire.fromJson(await read('questionnaire.json')),
      game: GameContent.fromJson(await read('premier_mois.json')),
    );
  }
}

String capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

// ---------------------------------------------------------------- Programmes

class Program {
  Program({
    required this.id,
    required this.title,
    required this.emoji,
    required this.months,
    required this.weeks,
  });

  final String id;
  final String title;
  final String emoji;
  final List<ProgramMonth> months;
  final List<ProgramWeek> weeks;

  int get totalDays => weeks.length * 7;

  ProgramMonth month(int number) => months.firstWhere((m) => m.number == number);

  factory Program.fromJson(Map<String, dynamic> j) => Program(
        id: j['id'],
        title: j['title'],
        emoji: j['emoji'],
        months: [for (final m in j['months']) ProgramMonth.fromJson(m)],
        weeks: [for (final w in j['weeks']) ProgramWeek.fromJson(w)],
      );
}

class ProgramMonth {
  ProgramMonth({required this.number, required this.emoji, required this.title, required this.objective});
  final int number;
  final String emoji;
  final String title;
  final String objective;

  factory ProgramMonth.fromJson(Map<String, dynamic> j) =>
      ProgramMonth(number: j['number'], emoji: j['emoji'], title: j['title'], objective: capitalize(j['objective']));
}

class ProgramDay {
  ProgramDay({required this.day, required this.question, required this.bonus, required this.smallChallenge});
  final int day;
  final String question;
  final String bonus;
  final String smallChallenge;

  factory ProgramDay.fromJson(Map<String, dynamic> j) =>
      ProgramDay(day: j['day'], question: j['question'], bonus: j['bonus'], smallChallenge: j['smallChallenge']);
}

class Meeting {
  Meeting({this.title, this.text, this.steps = const []});
  final String? title;
  final String? text;
  final List<String> steps;

  factory Meeting.fromJson(Map<String, dynamic> j) => Meeting(
        title: j['title'] == null ? null : capitalize(j['title']),
        text: j['text'] == null ? null : capitalize(j['text']),
        steps: [for (final s in (j['steps'] ?? [])) s as String],
      );
}

class ProgramWeek {
  ProgramWeek({
    required this.number,
    required this.month,
    required this.emoji,
    required this.title,
    this.objective,
    this.intro,
    this.days = const [],
    this.questions = const [],
    this.bonus,
    required this.bigChallenge,
    required this.meeting,
    this.notes = const [],
  });

  final int number;
  final int month;
  final String emoji;
  final String title;
  final String? objective;
  final String? intro;

  /// Premier mois : une question, un bonus et un petit défi par jour.
  final List<ProgramDay> days;

  /// Mois suivants : 3 ou 4 questions à répondre dans la semaine.
  final List<String> questions;
  final String? bonus;
  final String bigChallenge;
  final Meeting meeting;
  final List<String> notes;

  bool get isDaily => days.isNotEmpty;

  factory ProgramWeek.fromJson(Map<String, dynamic> j) => ProgramWeek(
        number: j['number'],
        month: j['month'],
        emoji: j['emoji'],
        title: j['title'],
        objective: j['objective'] == null ? null : capitalize(j['objective']),
        intro: j['intro'],
        days: [for (final d in (j['days'] ?? [])) ProgramDay.fromJson(d)],
        questions: [for (final q in (j['questions'] ?? [])) q as String],
        bonus: j['bonus'] == null ? null : capitalize(j['bonus']),
        bigChallenge: capitalize(j['bigChallenge']),
        meeting: Meeting.fromJson(j['meeting']),
        notes: [for (final n in (j['notes'] ?? [])) n as String],
      );
}

// ---------------------------------------------------------------- Entretien

class EntretienQuestion {
  EntretienQuestion(this.text, this.locked);
  final String text;
  final bool locked;
}

class EntretienTheme {
  EntretienTheme({required this.weekday, required this.emoji, required this.title, required this.questions});
  final int weekday; // 1 = lundi
  final String emoji;
  final String title;
  final List<EntretienQuestion> questions;
}

class Suggestion {
  Suggestion({required this.family, required this.emoji, required this.title, this.text = ''});
  final String family;
  final String emoji;
  final String title;
  final String text;
}

class EntretienBank {
  EntretienBank({required this.themes, required this.challenges, required this.meetings});
  final List<EntretienTheme> themes;
  final List<Suggestion> challenges;
  final List<Suggestion> meetings;

  EntretienTheme themeFor(int weekday) => themes.firstWhere((t) => t.weekday == weekday);

  factory EntretienBank.fromJson(Map<String, dynamic> j) => EntretienBank(
        themes: [
          for (final t in j['themes'])
            EntretienTheme(
              weekday: t['weekday'],
              emoji: t['emoji'],
              title: t['title'],
              questions: [for (final q in t['questions']) EntretienQuestion(q['text'], q['locked'])],
            ),
        ],
        challenges: [
          for (final c in j['challenges']) Suggestion(family: c['family'], emoji: c['emoji'], title: c['text']),
        ],
        meetings: [
          for (final m in j['meetings'])
            Suggestion(family: m['family'], emoji: m['emoji'], title: m['title'], text: capitalize(m['text'])),
        ],
      );
}

// ---------------------------------------------------------------- Questionnaire

class QItem {
  QItem({required this.id, required this.text, required this.reversed});
  final String id;
  final String text;
  final bool reversed;
}

class QDomain {
  QDomain({required this.id, required this.emoji, required this.title, required this.items});
  final String id;
  final String emoji;
  final String title;
  final List<QItem> items;
}

class SafetyQuestion {
  SafetyQuestion({required this.id, required this.text, required this.level, required this.condition});
  final String id;
  final String text;
  final String level; // red | orange
  final String? condition; // babyUnder1
}

class Questionnaire {
  Questionnaire({required this.domains, required this.safety});
  final List<QDomain> domains;
  final List<SafetyQuestion> safety;

  List<QItem> get allItems => [for (final d in domains) ...d.items];
  QDomain domain(String id) => domains.firstWhere((d) => d.id == id);

  factory Questionnaire.fromJson(Map<String, dynamic> j) => Questionnaire(
        domains: [
          for (final d in j['domains'])
            QDomain(
              id: d['id'],
              emoji: d['emoji'],
              title: d['title'],
              items: [for (final i in d['items']) QItem(id: i['id'], text: i['text'], reversed: i['reversed'])],
            ),
        ],
        safety: [
          for (final s in j['safety'])
            SafetyQuestion(id: s['id'], text: s['text'], level: s['level'], condition: s['condition']),
        ],
      );
}

// ---------------------------------------------------------------- Jeu « Le premier mois »

/// Une carte du jeu : question (q), ceci ou cela (cc), devine (dv) ou mise en situation (sc).
class GameCard {
  GameCard({required this.id, required this.type, required this.text, this.options = const [], this.title, this.questions = const []});
  final String id;
  final String type;
  final String text;
  final List<String> options;
  final String? title;
  final List<String> questions;

  factory GameCard.fromJson(Map<String, dynamic> j) => GameCard(
        id: j['id'],
        type: j['type'],
        text: j['text'],
        options: List<String>.from(j['options'] ?? []),
        title: j['title'],
        questions: List<String>.from(j['questions'] ?? []),
      );
}

class GameDeck {
  GameDeck({required this.id, required this.emoji, required this.title, required this.fromDay, required this.cards});
  final String id;
  final String emoji;
  final String title;
  final int fromDay;
  final List<GameCard> cards;

  factory GameDeck.fromJson(Map<String, dynamic> j) => GameDeck(
        id: j['id'],
        emoji: j['emoji'],
        title: j['title'],
        fromDay: j['fromDay'],
        cards: [for (final c in j['cards']) GameCard.fromJson(c)],
      );
}

class DateIdea {
  DateIdea({required this.title, required this.trigger, required this.modest});
  final String title;
  final List<String> trigger;
  final bool modest; // proposée aussi en mode Pudeur
  factory DateIdea.fromJson(Map<String, dynamic> j) =>
      DateIdea(title: j['title'], trigger: List<String>.from(j['trigger']), modest: j['modest']);
}

class GameContent {
  GameContent({required this.levels, required this.faith, required this.intimate, required this.scenarios, required this.ideas});
  final List<GameDeck> levels;
  final GameDeck faith;
  final GameDeck intimate;
  final List<GameCard> scenarios;
  final List<DateIdea> ideas;

  List<GameDeck> get allDecks => [...levels, faith, intimate];

  factory GameContent.fromJson(Map<String, dynamic> j) => GameContent(
        levels: [for (final d in j['levels']) GameDeck.fromJson(d)],
        faith: GameDeck.fromJson(j['faith']),
        intimate: GameDeck.fromJson(j['intimate']),
        scenarios: [for (final c in j['scenarios']) GameCard.fromJson(c)],
        ideas: [for (final i in j['ideas']) DateIdea.fromJson(i)],
      );
}
