import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../logic/grammar.dart';
import '../../logic/today.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// Répondre à une question, puis découvrir les deux réponses.
class AnswerScreen extends StatefulWidget {
  const AnswerScreen({super.key, required this.slot});
  final QuestionSlot slot;
  @override
  State<AnswerScreen> createState() => _AnswerScreenState();
}

class _AnswerScreenState extends State<AnswerScreen> {
  final _text = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final a = s.answers[widget.slot.key];
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(widget.slot.label)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(widget.slot.text, style: t.headlineMedium),
                const SizedBox(height: 24),
                if (a?.mine == null) ..._writeAnswer(s) else if (a!.partner == null) ..._waiting(s, a) else ..._reveal(s, a),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _writeAnswer(AppState s) => [
        TextField(
          controller: _text,
          autofocus: true,
          minLines: 5,
          maxLines: 10,
          decoration: const InputDecoration(hintText: 'Ta réponse…'),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        Text(
          '🔒 ${s.partnerName} ne verra ta réponse qu\'après avoir répondu.',
          style: const TextStyle(color: DuomiColors.inkSoft),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _text.text.trim().isEmpty ? null : () => s.answer(widget.slot.key, widget.slot.text, _text.text),
          child: const Text('Envoyer'),
        ),
        if (widget.slot.locked)
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Passer cette question')),
      ];

  List<Widget> _waiting(AppState s, SharedAnswer a) => [
        _Bubble(name: 'Toi', text: a.mine!, mine: true),
        const SizedBox(height: 28),
        const Center(child: Text('🔒', style: TextStyle(fontSize: 48))),
        const SizedBox(height: 10),
        Text(
          'Ta réponse est cachée jusqu\'à ce ${queName(s.partnerName)} réponde.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        const Text('Tu recevras une notification dès que vos réponses seront prêtes.',
            textAlign: TextAlign.center, style: TextStyle(color: DuomiColors.inkSoft)),
        if (AppState.demoMode) ...[
          const SizedBox(height: 20),
          Text('🧪 Démo : ${s.partnerName} répond dans quelques secondes…',
              textAlign: TextAlign.center, style: const TextStyle(color: DuomiColors.inkSoft)),
        ],
      ];

  List<Widget> _reveal(AppState s, SharedAnswer a) => [
        _Bubble(name: 'Toi', text: a.mine!, mine: true),
        const SizedBox(height: 14),
        _Bubble(name: s.partnerName, text: a.partner!, mine: false),
        const SizedBox(height: 26),
        Text('Ta réaction', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final r in const ['❤️', '😂', '🤗', '🥹', '💬 On en parle ce soir ?'])
              ChoiceChip(
                label: Text(r, style: const TextStyle(fontSize: 16)),
                selected: a.reaction == r,
                selectedColor: DuomiColors.peach,
                onSelected: (_) => s.react(widget.slot.key, r),
              ),
          ],
        ),
      ];
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.name, required this.text, required this.mine});
  final String name;
  final String text;
  final bool mine;

  @override
  Widget build(BuildContext context) => Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              Text(name, style: const TextStyle(fontWeight: FontWeight.w800, color: DuomiColors.inkSoft)),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: mine ? DuomiColors.terracotta : Colors.white,
                  border: mine ? null : Border.all(color: DuomiColors.line),
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(20),
                    topRight: const Radius.circular(20),
                    bottomLeft: Radius.circular(mine ? 20 : 4),
                    bottomRight: Radius.circular(mine ? 4 : 20),
                  ),
                ),
                child: Text(
                  text,
                  style: TextStyle(fontSize: 16, height: 1.45, color: mine ? Colors.white : DuomiColors.ink),
                ),
              ),
            ],
          ),
        ),
      );
}

/// Simple accès pour ouvrir une réponse passée depuis l'historique.
class PastAnswerScreen extends StatelessWidget {
  const PastAnswerScreen({super.key, required this.answerKey});
  final String answerKey;

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppState>().answers[answerKey]!;
    return AnswerScreen(slot: QuestionSlot(key: answerKey, text: a.question ?? '', label: 'Vos réponses'));
  }
}

/// Carte compacte utilisée dans l'historique.
class AnswerTile extends StatelessWidget {
  const AnswerTile({super.key, required this.answerKey, required this.a});
  final String answerKey;
  final SharedAnswer a;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: DuomiCard(
          padding: const EdgeInsets.all(16),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PastAnswerScreen(answerKey: answerKey))),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.question ?? '', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    const SizedBox(height: 4),
                    Text(a.at == null ? '' : DateFormat('EEEE d MMMM', 'fr_FR').format(parseDate(a.at!)), style: const TextStyle(color: DuomiColors.inkSoft, fontSize: 12)),
                  ],
                ),
              ),
              if (a.reaction != null) Text(a.reaction!.split(' ').first, style: const TextStyle(fontSize: 18)),
              const Icon(Icons.chevron_right, color: DuomiColors.inkSoft),
            ],
          ),
        ),
      );
}
