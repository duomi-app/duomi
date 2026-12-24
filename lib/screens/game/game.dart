import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../content/content.dart';
import '../../logic/game.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// Ouvre le jeu : d'abord les questions de départ si c'est la première fois.
void openGame(BuildContext context) {
  final s = context.read<AppState>();
  Navigator.push(context, MaterialPageRoute(builder: (_) => s.gameStart == null ? const GameIntroScreen() : const GameHomeScreen()));
}

// ---------------------------------------------------------------- Questions de départ

class GameIntroScreen extends StatefulWidget {
  const GameIntroScreen({super.key});
  @override
  State<GameIntroScreen> createState() => _GameIntroScreenState();
}

class _GameIntroScreenState extends State<GameIntroScreen> {
  String? _faith;
  bool? _pudeur;

  static const _faiths = [
    ('aucune', 'Aucune'),
    ('culturelle', 'Plutôt culturelle'),
    ('importante', 'Importante'),
    ('centrale', 'Centrale'),
    ('nsp', 'Je préfère ne pas répondre'),
  ];

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return StepScaffold(
      title: 'Le premier mois',
      button: "C'est parti !",
      onButton: _faith == null || _pudeur == null
          ? null
          : () {
              s.update((x) {
                x.gameStart = x.todayKey;
                x.gameFaith = _faith;
                x.gamePudeur = _pudeur!;
              });
              s.answer(pudeurKey, 'Mode Pudeur', _pudeur! ? 'oui' : 'non');
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const GameHomeScreen()));
            },
      children: [
        const Text(
          '30 jours pour apprendre à vous connaître, du plus léger au plus profond. '
          'Chaque jour : une carte et une petite mise en situation. Chacun répond sur son téléphone, '
          'et les réponses se dévoilent quand vous avez répondu tous les deux.',
          style: TextStyle(fontSize: 17, height: 1.45),
        ),
        const SizedBox(height: 24),
        const Text('Quelle place a la foi ou la spiritualité dans ta vie ?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const Text('Facultatif. Ta réponse reste sur ton téléphone.', style: TextStyle(color: DuomiColors.inkSoft)),
        const SizedBox(height: 10),
        for (final f in _faiths) ChoiceTile(label: f.$2, selected: _faith == f.$1, onTap: () => setState(() => _faith = f.$1)),
        const SizedBox(height: 18),
        const Text('Tu préfères aller doucement sur certains sujets ?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const Text(
          'Le mode Pudeur masque le paquet « Plus intime » et propose des rendez-vous en journée, dans des lieux publics.',
          style: TextStyle(color: DuomiColors.inkSoft),
        ),
        const SizedBox(height: 10),
        ChoiceTile(label: 'Oui, active le mode Pudeur', selected: _pudeur == true, onTap: () => setState(() => _pudeur = true)),
        ChoiceTile(label: 'Non, tout me va', selected: _pudeur == false, onTap: () => setState(() => _pudeur = false)),
      ],
    );
  }
}

// ---------------------------------------------------------------- Accueil du jeu

class GameHomeScreen extends StatefulWidget {
  const GameHomeScreen({super.key});
  @override
  State<GameHomeScreen> createState() => _GameHomeScreenState();
}

class _GameHomeScreenState extends State<GameHomeScreen> {
  bool _testAll = false; // aperçu : tout débloquer pour tester

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final g = context.read<Content>().game;
    final t = Theme.of(context).textTheme;
    final day = s.gameDay;
    final card = s.dailyCard(g);
    final scenario = s.dailyScenario(g);
    final idea = day >= 3 ? s.dateIdea(g) : null;
    final level = g.levels.lastWhere((l) => day >= l.fromDay);
    final next = g.levels.where((l) => l.fromDay > day).firstOrNull;
    final decks = [...g.levels, g.faith, if (!s.pudeurOn) g.intimate];

    return Scaffold(
      appBar: AppBar(title: const Text('Le premier mois')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Text(day > 30 ? 'Le mois est terminé 🎉' : 'Jour $day sur 30', style: t.headlineMedium),
              const SizedBox(height: 4),
              Text(
                '${level.emoji} Niveau : ${level.title}',
                style: const TextStyle(color: DuomiColors.terracottaDark, fontWeight: FontWeight.w800),
              ),
              if (next != null)
                Text(
                  'Prochain niveau, ${next.title} : dans ${next.fromDay - day} jour${next.fromDay - day > 1 ? 's' : ''}',
                  style: const TextStyle(color: DuomiColors.inkSoft),
                ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: (day / 30).clamp(0, 1),
                  minHeight: 8,
                  color: DuomiColors.terracotta,
                  backgroundColor: DuomiColors.peach,
                ),
              ),
              const SizedBox(height: 20),
              if (day >= 30) ...[_BilanBanner(onTap: () => _push(const BilanScreen())), const SizedBox(height: 16)],
              if (card != null) ...[
                const CardLabel('🃏', 'La carte du jour'),
                const SizedBox(height: 8),
                _CardTile(card: card, label: level.title, big: true),
                const SizedBox(height: 16),
              ],
              if (day <= 30) ...[
                const CardLabel('🎬', 'La mise en situation du jour'),
                const SizedBox(height: 8),
                _CardTile(card: scenario, label: 'Mise en situation $day', big: true),
                const SizedBox(height: 16),
              ],
              if (idea != null) ...[
                DuomiCard(
                  color: const Color(0xFFFFF1E6),
                  child: Row(
                    children: [
                      const Text('💡', style: TextStyle(fontSize: 26)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'IDÉE DE RENDEZ-VOUS',
                              style: TextStyle(fontSize: 12, letterSpacing: 1.1, fontWeight: FontWeight.w800, color: DuomiColors.inkSoft),
                            ),
                            Text(idea.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              const CardLabel('🗂️', 'Piocher une carte en plus'),
              const SizedBox(height: 8),
              for (final d in decks)
                _DeckTile(
                  deck: d,
                  open: s.deckOpen(d, g, testAll: _testAll),
                  onTap: () => _openDeck(d),
                ),
              const SizedBox(height: 8),
              OutlinedButton(onPressed: () => _push(const BilanScreen()), child: const Text('Voir notre bilan')),
              const SizedBox(height: 24),
              SwitchListTile(
                value: _testAll,
                onChanged: (v) => setState(() => _testAll = v),
                activeThumbColor: DuomiColors.terracotta,
                title: const Text('Aperçu : débloquer tous les niveaux'),
                subtitle: const Text('Pour tester le jeu sans attendre les jours. Le paquet intime reste fermé.'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _push(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

  void _openDeck(GameDeck d) {
    final s = context.read<AppState>();
    final g = context.read<Content>().game;
    if (d.id == g.intimate.id && !s.intimateUnlocked) {
      _askIntimate();
      return;
    }
    if (!s.deckOpen(d, g, testAll: _testAll)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ce paquet s\'ouvre au jour ${d.fromDay}.')));
      return;
    }
    _push(DeckScreen(deck: d));
  }

  void _askIntimate() {
    final s = context.read<AppState>();
    final mine = s.answers[intimateKey]?.mine == 'oui';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('🔒 Plus intime'),
        content: Text(
          mine
              ? 'Tu as dit que tu te sentais prêt. Le paquet s\'ouvrira quand ${s.partnerName} le dira aussi. '
                    "Tu ne sauras pas si c'est déjà fait : pas de pression."
              : 'Des questions sur la tendresse, le désir et le consentement, sans rien de cru. '
                    'Le paquet s\'ouvre seulement si vous dites tous les deux que vous êtes prêts. '
                    "L'autre ne saura pas si tu l'as dit.",
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(mine ? 'OK' : 'Pas encore')),
          if (!mine)
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: () {
                s.answer(intimateKey, 'Paquet Plus intime', 'oui');
                Navigator.pop(ctx);
              },
              child: Text(s.agreeForMe('Je me sens prêt')),
            ),
        ],
      ),
    );
  }
}

class _BilanBanner extends StatelessWidget {
  const _BilanBanner({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => DuomiCard(
    color: DuomiColors.peach,
    onTap: onTap,
    child: const Row(
      children: [
        Text('💌', style: TextStyle(fontSize: 28)),
        SizedBox(width: 12),
        Expanded(
          child: Text(
            'Votre bilan du mois est prêt. Touchez pour le découvrir.',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
        ),
      ],
    ),
  );
}

class _DeckTile extends StatelessWidget {
  const _DeckTile({required this.deck, required this.open, required this.onTap});
  final GameDeck deck;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final done = deck.cards.where(s.iAnswered).length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DuomiCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        onTap: onTap,
        child: Opacity(
          opacity: open ? 1 : 0.55,
          child: Row(
            children: [
              Text(deck.emoji, style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(deck.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    Text(
                      open ? '$done / ${deck.cards.length} cartes' : 'Fermé',
                      style: const TextStyle(color: DuomiColors.inkSoft, fontSize: 13),
                    ),
                  ],
                ),
              ),
              Icon(open ? Icons.chevron_right : Icons.lock_outline, color: DuomiColors.inkSoft),
            ],
          ),
        ),
      ),
    );
  }
}

/// Une carte dans une liste : texte + où on en est.
class _CardTile extends StatelessWidget {
  const _CardTile({required this.card, required this.label, this.big = false});
  final GameCard card;
  final String label;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final mine = s.iAnswered(card);
    final theirs = s.partnerDidAnswer(card);
    final r = s.result(card);
    final status = switch ((mine, theirs)) {
      (false, true) => '${s.partnerName} a répondu, à ton tour ! 👀',
      (false, false) => 'À toi de jouer',
      (true, false) => 'En attente de ${s.partnerName} 🔒',
      (true, true) => r == CardResult.pending ? 'Réponses dévoilées : votez A ou B' : _resultLabel(r),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DuomiCard(
        color: big ? DuomiColors.peach : null,
        padding: EdgeInsets.all(big ? 20 : 16),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => GameCardScreen(card: card, label: label),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Pill(_typeLabel(card.type), color: Colors.white),
            const SizedBox(height: 10),
            Text(
              s.agreeForMe(card.type == 'sc' ? card.title! : card.text),
              style: big ? Theme.of(context).textTheme.headlineSmall : const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            if (card.type == 'sc') ...[const SizedBox(height: 6), Text(s.agreeForMe(card.text), style: const TextStyle(fontSize: 16))],
            const SizedBox(height: 10),
            Text(
              status,
              style: const TextStyle(fontWeight: FontWeight.w700, color: DuomiColors.inkSoft),
            ),
          ],
        ),
      ),
    );
  }
}

String _typeLabel(String type) => switch (type) {
  'cc' => '⚡ Ceci ou cela',
  'dv' => '🔮 Devine',
  'sc' => '🎬 Mise en situation',
  _ => '💬 Question',
};

String _resultLabel(CardResult r) => switch (r) {
  CardResult.a => '🅰️ Visions proches',
  CardResult.b => '🅱️ Visions différentes',
  CardResult.discuss => '💬 À discuter',
  CardResult.skipped => '🃏 Carte passée',
  CardResult.pending => '',
};

// ---------------------------------------------------------------- Un paquet

class DeckScreen extends StatelessWidget {
  const DeckScreen({super.key, required this.deck});
  final GameDeck deck;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('${deck.emoji} ${deck.title}')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [for (final c in deck.cards) _CardTile(card: c, label: deck.title)],
        ),
      ),
    ),
  );
}

// ---------------------------------------------------------------- Jouer une carte

class GameCardScreen extends StatefulWidget {
  const GameCardScreen({super.key, required this.card, required this.label});
  final GameCard card;
  final String label;
  @override
  State<GameCardScreen> createState() => _GameCardScreenState();
}

class _GameCardScreenState extends State<GameCardScreen> {
  final _a = TextEditingController();
  final _b = TextEditingController();

  GameCard get c => widget.card;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context).textTheme;
    final a = s.cardAnswer(c);
    return Scaffold(
      appBar: AppBar(title: Text(widget.label)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Pill(_typeLabel(c.type)),
                const SizedBox(height: 14),
                if (c.type == 'sc') ...[
                  Text(c.title!, style: t.headlineMedium),
                  const SizedBox(height: 8),
                  Text(s.agreeForMe(c.text), style: t.bodyLarge),
                ] else
                  Text(s.agreeForMe(c.text), style: t.headlineMedium),
                const SizedBox(height: 24),
                if (a?.mine == null) ..._write(s) else if (a!.partner == null) ..._waiting(s, a) else ..._reveal(s, a),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _send(AppState s, String text) => s.answer(cardKey(c), c.type == 'sc' ? '${c.title} · ${c.text}' : c.text, text);

  List<Widget> _write(AppState s) {
    final joker = TextButton(onPressed: () => _send(s, jokerText), child: const Text('🃏 Joker : passer cette carte'));
    final note = Text(
      '🔒 ${s.partnerName} ne verra ta réponse qu\'après avoir répondu.',
      style: const TextStyle(color: DuomiColors.inkSoft),
    );
    switch (c.type) {
      case 'cc':
        return [
          for (final o in c.options)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(64)),
                onPressed: () => _send(s, o),
                child: Text(o, style: const TextStyle(fontSize: 19)),
              ),
            ),
          note,
        ];
      case 'dv':
      case 'sc':
        final labels = c.type == 'dv'
            ? ['Ta réponse', 'Ce que ${s.partnerName} va répondre, selon toi']
            : [for (final q in c.questions) s.agreeForMe(q)];
        final ready = _a.text.trim().isNotEmpty && _b.text.trim().isNotEmpty;
        return [
          for (final (i, ctl) in [_a, _b].indexed) ...[
            Text(labels[i], style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 6),
            TextField(controller: ctl, minLines: 2, maxLines: 5, onChanged: (_) => setState(() {})),
            const SizedBox(height: 16),
          ],
          note,
          const SizedBox(height: 16),
          FilledButton(
            onPressed: !ready
                ? null
                : () => _send(
                    s,
                    c.type == 'dv'
                        ? 'Ma réponse : ${_a.text.trim()}\nCe que je pensais que tu dirais : ${_b.text.trim()}'
                        : '1. ${_a.text.trim()}\n2. ${_b.text.trim()}',
                  ),
            child: const Text('Envoyer'),
          ),
          joker,
        ];
      default:
        return [
          TextField(
            controller: _a,
            minLines: 4,
            maxLines: 10,
            decoration: const InputDecoration(hintText: 'Ta réponse…'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          note,
          const SizedBox(height: 16),
          FilledButton(onPressed: _a.text.trim().isEmpty ? null : () => _send(s, _a.text.trim()), child: const Text('Envoyer')),
          joker,
        ];
    }
  }

  List<Widget> _waiting(AppState s, SharedAnswer a) => [
    _Bubble(name: 'Toi', text: a.mine!, mine: true),
    const SizedBox(height: 28),
    const Center(child: Text('🔒', style: TextStyle(fontSize: 44))),
    const SizedBox(height: 8),
    Text(
      'Les réponses se dévoileront quand ${s.partnerName} aura joué cette carte.',
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.titleLarge,
    ),
  ];

  List<Widget> _reveal(AppState s, SharedAnswer a) {
    final r = s.result(c);
    final skipped = r == CardResult.skipped;
    final v = s.answers[voteKey(c)];
    return [
      _Bubble(name: 'Toi', text: a.mine!, mine: true),
      const SizedBox(height: 12),
      _Bubble(name: s.partnerName, text: a.partner!, mine: false),
      const SizedBox(height: 24),
      if (c.type == 'cc')
        _ResultBox(text: a.mine == a.partner ? '🎉 Même choix ! Un point commun de plus.' : '🙃 Pas le même choix : de quoi en parler !')
      else if (skipped)
        const _ResultBox(text: '🃏 Carte passée. Pas de souci : on n\'est jamais obligé.')
      else if (v?.mine == null) ...[
        Text('Vos visions sur cette carte sont…', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final (letter, label) in [('A', 'Proches'), ('B', 'Différentes')]) ...[
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(70)),
                  onPressed: () => s.answer(voteKey(c), 'Vote', letter),
                  child: Text(
                    '$letter\n$label',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              if (letter == 'A') const SizedBox(width: 12),
            ],
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Chacun vote de son côté. Si vous choisissez la même lettre, elle compte.',
          style: TextStyle(color: DuomiColors.inkSoft),
        ),
      ] else if (v!.partner == null)
        _ResultBox(text: 'Tu as voté ${v.mine}. En attente du vote de ${s.partnerName} 🔒')
      else
        _ResultBox(
          text:
              'Toi\u00a0: ${v.mine}   ·   ${s.partnerName}\u00a0: ${v.partner}\n\n' +
              switch (r) {
                CardResult.a => '🅰️ Vous avez voté A tous les deux : vos visions sont proches.',
                CardResult.b => '🅱️ Vous avez voté B tous les deux : vos visions sont différentes, et c\'est bien de le savoir.',
                _ => '💬 Vous n\'avez pas voté pareil : un sujet à discuter ensemble.',
              },
        ),
    ];
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.name, required this.text, required this.mine});
  final String name;
  final String text;
  final bool mine;
  @override
  Widget build(BuildContext context) => DuomiCard(
    color: mine ? DuomiColors.card : DuomiColors.peach,
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          style: const TextStyle(fontWeight: FontWeight.w900, color: DuomiColors.terracottaDark),
        ),
        const SizedBox(height: 6),
        Text(text, style: const TextStyle(fontSize: 17, height: 1.4)),
      ],
    ),
  );
}

class _ResultBox extends StatelessWidget {
  const _ResultBox({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => DuomiCard(
    color: const Color(0xFFFFF1E6),
    child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.4)),
  );
}

// ---------------------------------------------------------------- Bilan

class BilanScreen extends StatelessWidget {
  const BilanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final g = context.read<Content>().game;
    final t = Theme.of(context).textTheme;
    final cards = [for (final d in g.allDecks) ...d.cards, ...g.scenarios];
    final results = {for (final c in cards) c: s.result(c)};
    int count(CardResult r) => results.values.where((x) => x == r).length;
    final a = count(CardResult.a), b = count(CardResult.b), discuss = count(CardResult.discuss);
    final total = a + b + discuss;
    final common = [
      for (final c in g.levels.first.cards)
        if (c.type == 'cc' && results[c] == CardResult.a) s.cardAnswer(c)!.mine!,
    ];
    final toDiscuss = [
      for (final e in results.entries)
        if (e.value == CardResult.discuss) e.key,
    ];
    final devine = [for (final d in g.levels) ...d.cards.where((c) => c.type == 'dv' && results[c] != CardResult.pending)];

    final (String title, String text) = total < 10
        ? (
            'Bilan en cours',
            'Encore ${10 - total} carte${10 - total > 1 ? 's' : ''} à voter pour un premier bilan. Il se construit au fil du mois.',
          )
        : a > b * 1.5
        ? ('Majorité de A', 'Vous partagez beaucoup de choses et vos visions se rejoignent naturellement. Une belle base pour la suite.')
        : b > a * 1.5
        ? (
            'Majorité de B',
            'Vous voyez souvent les choses différemment. Ce n\'est pas un verdict : prenez le temps d\'en parler, avant d\'aller plus loin.',
          )
        : (
            'Mélange de A et de B',
            'Vous avez de nombreux points communs, et des différences qui peuvent vous enrichir. Continuez à en parler.',
          );

    return Scaffold(
      appBar: AppBar(title: const Text('Notre bilan')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(title, style: t.headlineMedium),
              const SizedBox(height: 8),
              Text(text, style: t.bodyLarge),
              const SizedBox(height: 16),
              DuomiCard(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    for (final (n, l) in [(a, '🅰️ Proches'), (b, '🅱️ Différentes'), (discuss, '💬 À discuter')])
                      Column(
                        children: [
                          Text('$n', style: t.headlineMedium),
                          Text(
                            l,
                            style: const TextStyle(color: DuomiColors.inkSoft, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              if (common.isNotEmpty) ...[
                const SizedBox(height: 20),
                const CardLabel('💞', 'Vos points communs'),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [for (final x in common) Pill(x)]),
              ],
              if (toDiscuss.isNotEmpty) ...[
                const SizedBox(height: 20),
                const CardLabel('💬', 'À discuter ensemble'),
                const SizedBox(height: 8),
                for (final c in toDiscuss)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('• ${s.agreeForMe(c.type == 'sc' ? c.title! : c.text)}', style: const TextStyle(fontSize: 16)),
                  ),
              ],
              if (devine.isNotEmpty) ...[
                const SizedBox(height: 20),
                const CardLabel('🔮', 'Cartes Devine'),
                const SizedBox(height: 8),
                Text(
                  'Vous avez joué ${devine.length} carte${devine.length > 1 ? 's' : ''} Devine. '
                  'Relisez-les ensemble : qui connaît le mieux l\'autre ?',
                ),
              ],
              const SizedBox(height: 24),
              const Text(
                'Le but n\'est pas d\'avoir le plus de A, mais de mieux se comprendre.',
                textAlign: TextAlign.center,
                style: TextStyle(fontStyle: FontStyle.italic, color: DuomiColors.inkSoft),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
