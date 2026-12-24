import '../content/content.dart';
import '../state/app_state.dart';

/// Règles du jeu « Le premier mois ». Les réponses sont des [SharedAnswer] ordinaires
/// (clé « pm/{carte} »), donc elles restent cachées jusqu'à ce que les deux aient répondu.
/// Le vote A/B de chaque carte est une seconde réponse, clé « pm/{carte}/v ».
const jokerText = 'Carte passée 🃏';

String cardKey(GameCard c) => 'pm/${c.id}';
String voteKey(GameCard c) => 'pm/${c.id}/v';
const pudeurKey = 'pm/meta/pudeur';
const intimateKey = 'pm/meta/intime';

enum CardResult { pending, a, b, discuss, skipped }

extension GameRules on AppState {
  SharedAnswer? cardAnswer(GameCard c) => answers[cardKey(c)];
  bool iAnswered(GameCard c) => cardAnswer(c)?.mine != null;
  bool partnerDidAnswer(GameCard c) => cardAnswer(c)?.partner != null || partnerAnswered.contains(cardKey(c));

  /// Le mode Pudeur s'applique au couple dès que l'un des deux l'a activé.
  bool get pudeurOn => gamePudeur || answers[pudeurKey]?.partner == 'oui';

  bool get intimateUnlocked =>
      !pudeurOn && answers[intimateKey]?.mine == 'oui' && answers[intimateKey]?.partner == 'oui';

  bool deckOpen(GameDeck d, GameContent g, {bool testAll = false}) {
    if (d.id == g.intimate.id) return intimateUnlocked;
    return testAll || gameDay >= d.fromDay;
  }

  CardResult result(GameCard c) {
    final a = cardAnswer(c);
    if (a?.mine == null || a?.partner == null) return CardResult.pending;
    if (a!.mine == jokerText || a.partner == jokerText) return CardResult.skipped;
    if (c.type == 'cc') return a.mine == a.partner ? CardResult.a : CardResult.b;
    final v = answers[voteKey(c)];
    if (v?.mine == null || v?.partner == null) return CardResult.pending;
    if (v!.mine != v.partner) return CardResult.discuss;
    return v.mine == 'A' ? CardResult.a : CardResult.b;
  }

  /// La carte du jour : celle répondue aujourd'hui, sinon la première pas encore répondue.
  GameCard? dailyCard(GameContent g) {
    final seq = [for (final d in g.levels) if (gameDay >= d.fromDay) ...d.cards];
    for (final c in seq) {
      if (cardAnswer(c)?.at == todayKey) return c;
    }
    for (final c in seq) {
      if (!iAnswered(c)) return c;
    }
    return null;
  }

  GameCard dailyScenario(GameContent g) => g.scenarios[(gameDay.clamp(1, g.scenarios.length)) - 1];

  /// Une idée de rendez-vous tirée de vos « Ceci ou cela » communs.
  DateIdea? dateIdea(GameContent g) {
    final common = <String>{
      for (final c in g.levels.first.cards)
        if (c.type == 'cc' && cardAnswer(c)?.mine != null && cardAnswer(c)?.mine == cardAnswer(c)?.partner)
          cardAnswer(c)!.mine!,
    };
    final ideas = g.ideas.where((i) => !pudeurOn || i.modest).toList();
    final week = (gameDay - 1) ~/ 7;
    final matching = ideas.where((i) => i.trigger.any(common.contains)).toList();
    if (matching.isNotEmpty) return matching[week % matching.length];
    return ideas.where((i) => i.trigger.isEmpty).firstOrNull;
  }
}
