import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../content/content.dart';
import '../../logic/today.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// Onglet « Défis » : le petit défi du jour, le défi de la semaine et le tête-à-tête.
class ChallengesScreen extends StatelessWidget {
  const ChallengesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final plan = buildToday(context.read<Content>(), s);
    final t = Theme.of(context).textTheme;
    final tasks = [plan.smallChallenge?.key, plan.bigChallenge.key, plan.meeting.key].whereType<String>();
    final left = tasks.where((k) => !s.done.contains(k)).length;

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              Text('Vos défis', style: t.headlineMedium),
              const SizedBox(height: 6),
              Text(
                left == 0 ? 'Tous vos défis sont faits, bravo ! 🎉' : 'Des petits gestes à faire ensemble, quand vous voulez.',
                style: const TextStyle(color: DuomiColors.inkSoft, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 18),
              if (plan.smallChallenge != null) ...[
                TaskCard(emoji: '✨', label: "Petit défi d'aujourd'hui", task: plan.smallChallenge!, s: s),
                const SizedBox(height: 14),
              ],
              TaskCard(emoji: '🎯', label: 'Défi de la semaine', task: plan.bigChallenge, s: s),
              const SizedBox(height: 14),
              MeetingCard(task: plan.meeting, s: s),
            ],
          ),
        ),
      ),
    );
  }

  /// Nombre de défis pas encore faits (pour la pastille de l'onglet).
  static int remaining(Content c, AppState s) {
    final plan = buildToday(c, s);
    return [plan.smallChallenge?.key, plan.bigChallenge.key, plan.meeting.key]
        .whereType<String>()
        .where((k) => !s.done.contains(k))
        .length;
  }
}

class TaskCard extends StatelessWidget {
  const TaskCard({super.key, required this.emoji, required this.label, required this.task, required this.s});
  final String emoji;
  final String label;
  final TaskSlot task;
  final AppState s;

  @override
  Widget build(BuildContext context) {
    final isDone = s.done.contains(task.key);
    return DuomiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardLabel(emoji, label, trailing: isDone ? const Pill('Fait ✓') : null),
          const SizedBox(height: 10),
          Text(task.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.4)),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => s.toggleDone(task.key),
              icon: Icon(isDone ? Icons.check_circle : Icons.radio_button_unchecked, color: DuomiColors.terracotta),
              label: Text(isDone ? 'Fait !' : "C'est fait"),
            ),
          ),
        ],
      ),
    );
  }
}

class MeetingCard extends StatelessWidget {
  const MeetingCard({super.key, required this.task, required this.s});
  final TaskSlot task;
  final AppState s;

  @override
  Widget build(BuildContext context) {
    final isDone = s.done.contains(task.key);
    final plan = s.meetingPlans[task.key];
    return DuomiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardLabel('☕', 'Tête-à-tête de la semaine', trailing: isDone ? const Pill('Fait ✓') : null),
          const SizedBox(height: 10),
          Text(task.title, style: Theme.of(context).textTheme.titleLarge),
          if (task.text != null) ...[const SizedBox(height: 6), Text(task.text!)],
          for (final (i, step) in task.steps.indexed)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${i + 1}.', style: const TextStyle(fontWeight: FontWeight.w900, color: DuomiColors.terracotta)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(step)),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              TextButton.icon(
                onPressed: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: s.today,
                    firstDate: s.today,
                    lastDate: s.today.add(const Duration(days: 14)),
                    locale: const Locale('fr', 'FR'),
                  );
                  if (d != null) s.planMeeting(task.key, dateKey(d));
                },
                icon: const Icon(Icons.event),
                label: Text(plan == null
                    ? 'Planifier'
                    : capitalize(DateFormat('EEEE d MMMM', 'fr_FR').format(parseDate(plan)))),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => s.toggleDone(task.key),
                child: Text(isDone ? 'Fait !' : "C'est fait"),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

