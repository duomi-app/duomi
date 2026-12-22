import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../content/content.dart';
import '../../logic/scoring.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../safety.dart';
import 'result.dart';

/// Introduction au questionnaire de départ.
class QuestionnaireIntroScreen extends StatelessWidget {
  const QuestionnaireIntroScreen({super.key, this.retake = false});
  final bool retake;

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    return StepScaffold(
      title: 'Notre point de départ',
      progress: retake ? null : 0.8,
      button: "C'est parti",
      onButton: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => QuestionnaireScreen(retake: retake)),
      ),
      children: [
        const SizedBox(height: 8),
        const Center(child: Text('📝', style: TextStyle(fontSize: 64))),
        const SizedBox(height: 16),
        Text('Où en est votre couple ?', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 16),
        DuomiCard(
          color: DuomiColors.peach,
          child: Text(
            "Réponds pour toi, honnêtement, en pensant aux dernières semaines. Il n'y a pas de bonne ou de mauvaise réponse. "
            "${state.partnerName} ne verra jamais tes réponses une par une : seulement un résumé bienveillant de votre couple.",
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
        const SizedBox(height: 16),
        const _Bullet('⏱️', 'Environ 6 minutes'),
        const _Bullet('🔒', 'Chacun répond seul, en secret'),
        const _Bullet('💞', 'Le résultat apparaît quand vous avez fini tous les deux'),
      ],
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.emoji, this.text);
  final String emoji;
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Text(emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
        ]),
      );
}

/// Les 32 affirmations, une par écran, dans un ordre mélangé.
class QuestionnaireScreen extends StatefulWidget {
  const QuestionnaireScreen({super.key, this.retake = false});
  final bool retake;
  @override
  State<QuestionnaireScreen> createState() => _QuestionnaireScreenState();
}

class _QuestionnaireScreenState extends State<QuestionnaireScreen> {
  late final List<QItem> _items;
  final Map<String, int?> _answers = {};
  int _index = 0;

  static const _scale = ['Pas du tout\nd\'accord', 'Plutôt pas\nd\'accord', 'Moyen-\nnement', 'Plutôt\nd\'accord', 'Tout à fait\nd\'accord'];

  @override
  void initState() {
    super.initState();
    final q = context.read<Content>().questionnaire;
    // Mélange qui évite que deux affirmations d'un même domaine se suivent.
    final r = Random(42);
    final pools = {for (final d in q.domains) d.id: [...d.items]..shuffle(r)};
    _items = [];
    String? last;
    while (pools.values.any((p) => p.isNotEmpty)) {
      final candidates = pools.entries.where((e) => e.value.isNotEmpty && e.key != last).toList();
      final pick = (candidates.isEmpty ? pools.entries.where((e) => e.value.isNotEmpty).toList() : candidates)
        ..sort((a, b) => b.value.length.compareTo(a.value.length));
      final e = pick[r.nextInt(min(2, pick.length))];
      _items.add(e.value.removeAt(0));
      last = e.key;
    }
  }

  void _answer(int? note) {
    setState(() => _answers[_items[_index].id] = note);
    Future.delayed(const Duration(milliseconds: 220), () {
      if (!mounted) return;
      if (_index < _items.length - 1) {
        setState(() => _index++);
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => PriorityScreen(answers: Map.of(_answers), retake: widget.retake)),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final item = _items[_index];
    final isIntimate = item.id.startsWith('H');
    final selected = _answers[item.id];
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => _index == 0 ? Navigator.pop(context) : setState(() => _index--),
        ),
        title: Text('${_index + 1} / ${_items.length}'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(6),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (_index + 1) / _items.length,
                minHeight: 6,
                backgroundColor: DuomiColors.peach,
                color: DuomiColors.terracotta,
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Spacer(),
                  Text(
                    state.agreeForMe(item.text),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: 25),
                  ),
                  const Spacer(),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var n = 1; n <= 5; n++)
                        Expanded(
                          child: GestureDetector(
                            onTap: () => _answer(n),
                            child: Column(
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 150),
                                  width: 48 + n.toDouble() * 0,
                                  height: 48,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: selected == n ? DuomiColors.terracotta : Colors.white,
                                    border: Border.all(color: selected == n ? DuomiColors.terracotta : DuomiColors.peachDeep, width: 2),
                                  ),
                                  child: Text(
                                    '$n',
                                    style: TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w900,
                                      color: selected == n ? Colors.white : DuomiColors.terracottaDark,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _scale[n - 1],
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 11, height: 1.2, color: DuomiColors.inkSoft, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (isIntimate)
                    TextButton(onPressed: () => _answer(null), child: const Text('🔒 Je préfère ne pas répondre'))
                  else
                    const SizedBox(height: 48),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// « Si une seule chose pouvait changer dans notre couple… »
class PriorityScreen extends StatefulWidget {
  const PriorityScreen({super.key, required this.answers, this.retake = false});
  final Map<String, int?> answers;
  final bool retake;
  @override
  State<PriorityScreen> createState() => _PriorityScreenState();
}

class _PriorityScreenState extends State<PriorityScreen> {
  final _text = TextEditingController();
  bool _share = false;

  @override
  Widget build(BuildContext context) {
    final partner = context.read<AppState>().partnerName;
    return StepScaffold(
      title: 'Ta priorité',
      button: 'Continuer',
      onButton: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SafetyQuestionsScreen(
            answers: widget.answers,
            priority: _text.text.trim(),
            share: _share,
            retake: widget.retake,
          ),
        ),
      ),
      children: [
        Text('Si une seule chose pouvait changer dans notre couple, ce serait…',
            style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 16),
        TextField(
          controller: _text,
          minLines: 4,
          maxLines: 8,
          decoration: const InputDecoration(hintText: 'Écris librement (facultatif)'),
        ),
        const SizedBox(height: 10),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _share,
          activeThumbColor: DuomiColors.terracotta,
          onChanged: (v) => setState(() => _share = v),
          title: Text("$partner peut voir cette phrase"),
          subtitle: Text(context.read<AppState>().agreeForMe('Sinon, elle reste visible par toi seul.')),
        ),
      ],
    );
  }
}

/// Les questions de sécurité, à la fin, jamais partagées.
class SafetyQuestionsScreen extends StatefulWidget {
  const SafetyQuestionsScreen({
    super.key,
    required this.answers,
    required this.priority,
    required this.share,
    this.retake = false,
  });
  final Map<String, int?> answers;
  final String priority;
  final bool share;
  final bool retake;
  @override
  State<SafetyQuestionsScreen> createState() => _SafetyQuestionsScreenState();
}

class _SafetyQuestionsScreenState extends State<SafetyQuestionsScreen> {
  final Map<String, String> _safety = {};

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final content = context.read<Content>();
    final questions = content.questionnaire.safety
        .where((s) => s.condition != 'babyUnder1' || state.babyUnder1)
        .toList();
    final ok = questions.every((q) => _safety.containsKey(q.id));
    return StepScaffold(
      title: 'Dernières questions',
      button: 'Terminer',
      onButton: ok ? () => _finish(questions) : null,
      children: [
        DuomiCard(
          color: DuomiColors.peach,
          child: Text(
            "🔒 Ces dernières questions restent entre toi et Duomi. ${state.partnerName} ne les verra jamais, "
            "ni tes réponses, ni le fait qu'on te les a posées.",
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
        const SizedBox(height: 18),
        for (final q in questions) ...[
          Text(state.agreeForMe(q.text), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final opt in const [('oui', 'Oui'), ('parfois', 'Parfois'), ('non', 'Non')]) ...[
                Expanded(
                  child: ChoiceTile(
                    label: opt.$2,
                    selected: _safety[q.id] == opt.$1,
                    onTap: () => setState(() => _safety[q.id] = opt.$1),
                  ),
                ),
                if (opt.$1 != 'non') const SizedBox(width: 8),
              ],
            ],
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  void _finish(List<SafetyQuestion> questions) {
    final state = context.read<AppState>();
    final content = context.read<Content>();
    state.update((s) {
      s.myQuestionnaire = widget.answers;
      s.myPriorityText = widget.priority;
      s.sharePriority = widget.share;
      s.mySafety = Map.of(_safety);
      s.questionnaireDate = s.todayKey;
    });
    state.quizFinished(content.questionnaire);
    final outcome = safetyOutcome(_safety, e4: widget.answers['E4']);
    void goResult() => Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => WaitingScreen(retake: widget.retake)),
          (r) => r.isFirst,
        );
    if (outcome == SafetyOutcome.none) {
      goResult();
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => SafetyOutcomeScreen(outcome: outcome, onContinue: goResult)),
      );
    }
  }
}
