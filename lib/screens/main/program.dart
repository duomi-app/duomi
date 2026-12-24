import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../content/content.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'us.dart';

class ProgramScreen extends StatelessWidget {
  const ProgramScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final c = context.read<Content>();
    final t = Theme.of(context).textTheme;
    final p = c.elan;

    if (s.programId != 'elan') return _EntretienOverview(s: s, c: c);

    final day = s.programDay;
    final currentWeek = ((day - 1) ~/ 7 + 1).clamp(1, p.weeks.length + 1);
    final finished = day > p.totalDays;

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              Text('${p.emoji} ${p.title}', style: t.headlineMedium),
              const SizedBox(height: 6),
              Text(
                finished ? 'Programme terminé 🎉' : 'Semaine $currentWeek sur ${p.weeks.length} · jour $day',
                style: const TextStyle(color: DuomiColors.inkSoft, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: (day / p.totalDays).clamp(0, 1),
                  minHeight: 10,
                  color: DuomiColors.terracotta,
                  backgroundColor: DuomiColors.peach,
                ),
              ),
              const SizedBox(height: 18),
              if (!finished) ...[
                const CardLabel('📍', 'Cette semaine'),
                const SizedBox(height: 10),
                _WeekTile(week: p.weeks[currentWeek - 1], state: 1),
                const SizedBox(height: 12),
              ],
              const CardLabel('📊', 'Où en êtes-vous ?'),
              const SizedBox(height: 10),
              ...usSections(context),
              const CardLabel('🗺️', 'Tout le programme'),
              const SizedBox(height: 12),
              for (final m in p.months) ...[
                Text('${m.emoji} Mois ${m.number} – ${m.title}', style: t.titleLarge),
                const SizedBox(height: 4),
                Text(m.objective, style: const TextStyle(color: DuomiColors.inkSoft)),
                const SizedBox(height: 12),
                for (final w in p.weeks.where((w) => w.month == m.number))
                  _WeekTile(week: w, state: w.number < currentWeek ? 0 : (w.number == currentWeek ? 1 : 2)),
                const SizedBox(height: 18),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _WeekTile extends StatelessWidget {
  const _WeekTile({required this.week, required this.state});
  final ProgramWeek week;
  final int state; // 0 passée, 1 en cours, 2 à venir

  @override
  Widget build(BuildContext context) {
    final locked = state == 2;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DuomiCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        color: state == 1 ? DuomiColors.peach : null,
        onTap: locked ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) => WeekScreen(week: week))),
        child: Opacity(
          opacity: locked ? 0.55 : 1,
          child: Row(
            children: [
              Text(week.emoji, style: const TextStyle(fontSize: 26)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Semaine ${week.number}', style: const TextStyle(color: DuomiColors.inkSoft, fontSize: 12, fontWeight: FontWeight.w800)),
                    Text(week.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              Icon(
                switch (state) { 0 => Icons.check_circle, 1 => Icons.play_circle_fill, _ => Icons.lock_outline },
                color: state == 2 ? DuomiColors.inkSoft : DuomiColors.terracotta,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Le détail d'une semaine.
class WeekScreen extends StatelessWidget {
  const WeekScreen({super.key, required this.week});
  final ProgramWeek week;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context).textTheme;
    Widget answeredMark(String key) => Icon(
          s.answers[key]?.mine != null ? Icons.check_circle : Icons.radio_button_unchecked,
          size: 20,
          color: DuomiColors.terracotta,
        );

    return Scaffold(
      appBar: AppBar(title: Text('Semaine ${week.number}')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text('${week.emoji} ${week.title}', style: t.headlineMedium),
              if (week.objective != null) ...[const SizedBox(height: 8), Text(week.objective!, style: t.bodyLarge)],
              if (week.intro != null) ...[const SizedBox(height: 8), Text(week.intro!, style: t.bodyLarge)],
              const SizedBox(height: 18),
              if (week.isDaily)
                for (final d in week.days)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: DuomiCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Pill('Jour ${d.day}'),
                            const Spacer(),
                            answeredMark('elan/d${d.day}'),
                          ]),
                          const SizedBox(height: 10),
                          Text('💬 ${s.agreeForMe(d.question)}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                          const SizedBox(height: 6),
                          Text('➕ ${s.agreeForMe(d.bonus)}'),
                          const SizedBox(height: 6),
                          Text('✨ ${d.smallChallenge}', style: const TextStyle(color: DuomiColors.inkSoft)),
                        ],
                      ),
                    ),
                  )
              else ...[
                const CardLabel('💬', 'Les questions de la semaine'),
                const SizedBox(height: 10),
                DuomiCard(
                  child: Column(
                    children: [
                      for (final (i, q) in week.questions.indexed)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              answeredMark('elan/w${week.number}/q${i + 1}'),
                              const SizedBox(width: 10),
                              Expanded(child: Text(s.agreeForMe(q), style: const TextStyle(fontSize: 16))),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                if (week.bonus != null) ...[
                  const SizedBox(height: 10),
                  Text('➕ Question bonus : ${s.agreeForMe(week.bonus!)}'),
                ],
              ],
              const SizedBox(height: 18),
              DuomiCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const CardLabel('🎯', 'Grand défi de la semaine'),
                    const SizedBox(height: 8),
                    Text(week.bigChallenge, style: const TextStyle(fontSize: 16)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              DuomiCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const CardLabel('☕', 'Tête-à-tête'),
                    const SizedBox(height: 8),
                    if (week.meeting.title != null) Text(week.meeting.title!, style: t.titleLarge),
                    if (week.meeting.text != null) Text(week.meeting.text!, style: const TextStyle(fontSize: 16)),
                    for (final (i, st) in week.meeting.steps.indexed)
                      Padding(padding: const EdgeInsets.only(top: 6), child: Text('${i + 1}. $st')),
                  ],
                ),
              ),
              for (final n in week.notes) ...[
                const SizedBox(height: 12),
                Text(n, style: const TextStyle(color: DuomiColors.inkSoft)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EntretienOverview extends StatelessWidget {
  const _EntretienOverview({required this.s, required this.c});
  final AppState s;
  final Content c;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              Text('🌳 Mode Entretien', style: t.headlineMedium),
              const SizedBox(height: 8),
              Text('Une question par jour, un défi et un tête-à-tête par semaine, pour que votre couple reste vivant.',
                  style: t.bodyLarge),
              const SizedBox(height: 18),
              const CardLabel('📊', 'Où en êtes-vous ?'),
              const SizedBox(height: 10),
              ...usSections(context),
              const CardLabel('📅', 'Un thème par jour'),
              const SizedBox(height: 10),
              DuomiCard(
                child: Column(
                  children: [
                    for (final th in c.entretien.themes)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(children: [
                          SizedBox(
                            width: 90,
                            child: Text(
                              const ['Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi', 'Dimanche'][th.weekday - 1],
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: th.weekday == s.today.weekday ? DuomiColors.terracotta : DuomiColors.ink,
                              ),
                            ),
                          ),
                          Text('${th.emoji} ${th.title}'),
                        ]),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              DuomiCard(
                color: DuomiColors.peach,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("${c.elan.emoji} ${c.elan.title}", style: t.titleLarge),
                    const SizedBox(height: 6),
                    const Text("4 mois pour sortir de la routine et se sentir aimés à nouveau."),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => showDialog(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: const Text("Commencer « Retrouver l'élan » ?"),
                          content: const Text('Le programme démarre aujourd\'hui, pour vous deux.'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
                            FilledButton(
                              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                              onPressed: () {
                                s.startProgram('elan');
                                Navigator.pop(context);
                              },
                              child: const Text('Commencer'),
                            ),
                          ],
                        ),
                      ),
                      child: const Text('Commencer ce programme'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
