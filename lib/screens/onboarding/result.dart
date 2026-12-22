import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../content/content.dart';
import '../../logic/scoring.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'welcome.dart';

/// « On attend [prénom] ! » — en démo, le partenaire termine au bout de quelques secondes.
class WaitingScreen extends StatefulWidget {
  const WaitingScreen({super.key, this.retake = false});
  final bool retake;
  @override
  State<WaitingScreen> createState() => _WaitingScreenState();
}

class _WaitingScreenState extends State<WaitingScreen> {
  bool _left = false;

  @override
  void initState() {
    super.initState();
    if (AppState.demoMode) {
      Future.delayed(const Duration(milliseconds: 2600), _showResult);
    }
  }

  void _showResult() {
    if (!mounted || _left) return;
    _left = true;
    context.read<AppState>().update((s) => s.resultSeen = true);
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ResultScreen(retake: widget.retake)));
  }

  /// En attendant le partenaire, on découvre Duomi en mode Entretien.
  void _continueMeanwhile() {
    final s = context.read<AppState>();
    if (s.programId == null) {
      s.startProgram('entretien');
      s.update((x) => x.resultSeen = false);
    } else {
      s.update((x) => x.onboardingDone = true);
    }
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final partner = s.partnerName;
    if (!AppState.demoMode && s.partnerSummary != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showResult());
    }
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const DuomiLogo(size: 80),
              const SizedBox(height: 24),
              Text('On attend $partner !', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 10),
              const Text('Votre profil de couple apparaîtra dès que vous aurez fini tous les deux.', textAlign: TextAlign.center),
              const SizedBox(height: 28),
              const SizedBox(width: 36, height: 36, child: CircularProgressIndicator(color: DuomiColors.terracotta)),
              if (AppState.demoMode) ...[
                const SizedBox(height: 22),
                Text('🧪 Démo : $partner répond en ce moment…', style: const TextStyle(color: DuomiColors.inkSoft)),
              ] else ...[
                const SizedBox(height: 22),
                if (!s.partnerJoined)
                  Text(
                    "$partner n'a pas encore rejoint Duomi.\nVotre code : ${s.inviteCode}",
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: DuomiColors.inkSoft, fontWeight: FontWeight.w700),
                  )
                else
                  Text('$partner remplit son questionnaire…', style: const TextStyle(color: DuomiColors.inkSoft)),
                const SizedBox(height: 28),
                FilledButton(onPressed: _continueMeanwhile, child: const Text('Découvrir Duomi en attendant')),
                const SizedBox(height: 6),
                Text(s.agreeForMe('Tu seras prévenu dès que votre profil sera prêt.'),
                    textAlign: TextAlign.center, style: TextStyle(color: DuomiColors.inkSoft, fontSize: 13)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

Color levelColor(Level? l) => switch (l) {
      Level.green => DuomiColors.green,
      Level.yellow => DuomiColors.yellow,
      Level.red => DuomiColors.red,
      null => DuomiColors.line,
    };

String levelLabel(Level? l) => switch (l) {
      Level.green => 'Une force',
      Level.yellow => 'À entretenir',
      Level.red => 'À travailler',
      null => '—',
    };

CoupleResult resultFor(Content c, AppState s) =>
    computeResult(c.questionnaire, summarize(c.questionnaire, s.myQuestionnaire), s.partnerSummary ?? QuizSummary.empty,
        hasKids: s.hasKids);

Recommendation recommendationFor(CoupleResult r, AppState s) {
  final safety = safetyOutcome(s.mySafety);
  return recommend(
    r,
    safetyRed: safety == SafetyOutcome.violence || safety == SafetyOutcome.immediate,
    recentInfidelity: s.recentEvent == 'infidelite',
    babyOrPregnancy: s.pregnant || s.babyUnder1,
    together1Year: s.relationshipStart == '<1',
  );
}

/// Notre profil de couple.
class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key, this.retake = false});
  final bool retake;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final content = context.read<Content>();
    final r = resultFor(content, state);
    final reco = recommendationFor(r, state);
    final t = Theme.of(context).textTheme;
    final first = r.priorities.isEmpty ? null : r.priorities.first.domain.id;

    void start(String id) {
      state.startProgram(id);
      Navigator.of(context).popUntil((route) => route.isFirst);
    }

    return StepScaffold(
      title: 'Notre profil de couple',
      button: reco.available
          ? (retake && state.programId == reco.programId ? 'Continuer mon programme' : 'Commencer : ${reco.title}')
          : "Commencer : Retrouver l'élan",
      onButton: () => retake && state.programId == reco.programId
          ? Navigator.of(context).popUntil((route) => route.isFirst)
          : start(reco.available ? reco.programId : 'elan'),
      secondary: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: TextButton(
          onPressed: () => retake
              ? Navigator.of(context).popUntil((route) => route.isFirst)
              : start('entretien'),
          child: Text(retake ? 'Garder mon programme actuel' : 'Plutôt le mode Entretien (5 min par jour)'),
        ),
      ),
      children: [
        Text('${state.myName} & ${state.partnerName}', textAlign: TextAlign.center, style: t.headlineMedium),
        const SizedBox(height: 4),
        const Text('Votre point de départ', textAlign: TextAlign.center, style: TextStyle(color: DuomiColors.inkSoft)),
        const SizedBox(height: 22),

        // 🌸 Forces
        if (r.strengths.isNotEmpty) ...[
          const CardLabel('🌸', 'Vos forces'),
          const SizedBox(height: 10),
          DuomiCard(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final d in r.strengths)
                  Pill('${d.domain.emoji} ${d.domain.title}', color: const Color(0xFFE4F1E6), textColor: const Color(0xFF2F6B3E)),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],

        // 🧭 Profils
        for (final p in r.profiles) ...[
          DuomiCard(
            color: DuomiColors.peach,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CardLabel(p.emoji, 'Votre profil'),
                const SizedBox(height: 8),
                Text(p.title, style: t.titleLarge),
                const SizedBox(height: 8),
                Text(p.explanation, style: t.bodyLarge),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 8),

        // 🎯 Priorités
        if (r.priorities.isNotEmpty) ...[
          const CardLabel('🎯', 'Vos 3 priorités'),
          const SizedBox(height: 10),
          DuomiCard(
            child: Column(
              children: [
                for (final (i, d) in r.priorities.indexed)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 14,
                          backgroundColor: DuomiColors.peach,
                          child: Text('${i + 1}', style: const TextStyle(fontWeight: FontWeight.w900, color: DuomiColors.terracottaDark)),
                        ),
                        const SizedBox(width: 12),
                        Text(d.domain.emoji, style: const TextStyle(fontSize: 18)),
                        const SizedBox(width: 8),
                        Expanded(child: Text(d.domain.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],

        // Tous les domaines
        const CardLabel('📊', 'Vos 8 domaines'),
        const SizedBox(height: 10),
        DuomiCard(
          child: Column(
            children: [for (final d in r.domains) DomainBar(d)],
          ),
        ),
        const SizedBox(height: 20),

        // 💬 Ce soir
        if (first != null) ...[
          DuomiCard(
            color: const Color(0xFFFFF1E6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CardLabel('💬', 'Une question pour ce soir'),
                const SizedBox(height: 10),
                Text('« ${state.agreeForMe(tonightQuestion[first]!)} »', style: t.titleLarge?.copyWith(fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],

        // 📋 Programme conseillé
        DuomiCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CardLabel('📋', 'Le programme conseillé'),
              const SizedBox(height: 10),
              Text(reco.title, style: t.titleLarge),
              const SizedBox(height: 6),
              Text(reco.reason),
              if (!reco.available) ...[
                const SizedBox(height: 10),
                const Pill('Bientôt disponible'),
                const SizedBox(height: 8),
                const Text("En attendant, « Retrouver l'élan » est un très bon point de départ.",
                    style: TextStyle(color: DuomiColors.inkSoft)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          "Ce profil n'est pas un diagnostic : c'est un point de départ pour parler ensemble.",
          textAlign: TextAlign.center,
          style: TextStyle(color: DuomiColors.inkSoft, fontSize: 13),
        ),
      ],
    );
  }
}

class DomainBar extends StatelessWidget {
  const DomainBar(this.d, {super.key});
  final DomainResult d;

  @override
  Widget build(BuildContext context) {
    final avg = d.average;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(d.domain.emoji),
              const SizedBox(width: 8),
              Expanded(child: Text(d.domain.title, style: const TextStyle(fontWeight: FontWeight.w700))),
              Text(levelLabel(d.level), style: TextStyle(color: levelColor(d.level), fontWeight: FontWeight.w800, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: avg == null ? 0 : (avg / 100).clamp(0.04, 1.0),
              minHeight: 10,
              backgroundColor: DuomiColors.line,
              color: levelColor(d.level),
            ),
          ),
        ],
      ),
    );
  }
}
