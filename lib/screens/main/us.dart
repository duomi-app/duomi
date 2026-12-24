import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../content/content.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../onboarding/questionnaire.dart';
import '../onboarding/result.dart';
import 'answer.dart';

/// Les points à évaluer (météo, thermomètre, profil, réponses), affichés dans l'onglet Programme.
List<Widget> usSections(BuildContext context) {
  final s = context.watch<AppState>();
  final c = context.read<Content>();
  final past = s.answers.entries.where((e) => e.value.bothAnswered && !e.key.startsWith('pm/')).toList();
  final r = s.myQuestionnaire.isEmpty ? null : resultFor(c, s);
  final days = [for (var i = 13; i >= 0; i--) s.today.subtract(Duration(days: i))];
  final thermo = s.thermometer.entries.where((e) => e.value.mine != null && e.value.partner != null).toList()
    ..sort((a, b) => a.key.compareTo(b.key));

  return [
    DuomiCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AnswersScreen())),
      child: Row(
        children: [
          const Text('💬', style: TextStyle(fontSize: 22)),
          const SizedBox(width: 14),
          Expanded(
            child: Text('Nos réponses (${past.length})', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          ),
          const Icon(Icons.chevron_right, color: DuomiColors.inkSoft),
        ],
      ),
    ),
    const SizedBox(height: 20),
    const CardLabel('🌦️', 'Notre météo, 14 derniers jours'),
    const SizedBox(height: 10),
    DuomiCard(
      child: Column(
        children: [
          for (final who in [('Toi', true), (s.partnerName, false)])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  SizedBox(width: 70, child: Text(who.$1, style: const TextStyle(fontWeight: FontWeight.w800))),
                  for (final d in days)
                    Expanded(
                      child: Center(
                        child: Builder(builder: (_) {
                          final w = s.weather[dateKey(d)];
                          final v = who.$2 ? w?.mine : w?.partner;
                          return v == null
                              ? const Text('·', style: TextStyle(color: DuomiColors.line, fontSize: 20))
                              : Text(weatherEmojis[v], style: const TextStyle(fontSize: 15));
                        }),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    ),
    const SizedBox(height: 20),
    if (thermo.isNotEmpty) ...[
      const CardLabel('🌡️', 'Le thermomètre du couple'),
      const SizedBox(height: 10),
      DuomiCard(
        child: Column(
          children: [
            for (final e in thermo)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  Expanded(child: Text(e.key == 'p0' ? 'Au départ' : 'Semaine ${int.parse(e.key.substring(1)) * 4}')),
                  Text('Toi ${e.value.mine}/10   ·   ${s.partnerName} ${e.value.partner}/10',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ]),
              ),
          ],
        ),
      ),
      const SizedBox(height: 20),
    ],
    if (r != null) ...[
      const CardLabel('💞', 'Notre profil de couple'),
      const SizedBox(height: 10),
      DuomiCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final p in r.profiles) Text('${p.emoji} ${p.title}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 8),
            for (final d in r.domains) DomainBar(d),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const QuestionnaireIntroScreen(retake: true)),
              ),
              child: const Text('Refaire le questionnaire'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
    ],
  ];
}

/// Toutes vos réponses passées, les plus récentes d'abord.
class AnswersScreen extends StatelessWidget {
  const AnswersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final past = s.answers.entries.where((e) => e.value.bothAnswered && !e.key.startsWith('pm/')).toList()
      ..sort((a, b) => (b.value.at ?? '').compareTo(a.value.at ?? ''));
    return Scaffold(
      appBar: AppBar(title: const Text('Nos réponses')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (past.isEmpty)
                const Text('Vos réponses apparaîtront ici dès que vous aurez répondu tous les deux.',
                    style: TextStyle(color: DuomiColors.inkSoft))
              else
                for (final e in past) AnswerTile(answerKey: e.key, a: e.value),
            ],
          ),
        ),
      ),
    );
  }
}
