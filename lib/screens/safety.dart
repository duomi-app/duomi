import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../logic/scoring.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class HelpNumber {
  const HelpNumber(this.number, this.title, this.detail, {this.sms = false});
  final String number;
  final String title;
  final String detail;
  final bool sms;
}

const helpNumbers = [
  HelpNumber('3114', 'Détresse, idées suicidaires', '24h/24, gratuit, confidentiel'),
  HelpNumber('3919', 'Violences conjugales', "Gratuit, anonyme, n'apparaît pas sur les factures"),
  HelpNumber('15', 'Urgence médicale', 'SAMU'),
  HelpNumber('17', 'Danger immédiat', 'Police secours'),
  HelpNumber('114', 'Urgence par SMS', 'Si vous ne pouvez pas parler', sms: true),
  HelpNumber('112', 'Urgence (Europe)', 'Depuis tout téléphone'),
];

Future<void> callNumber(HelpNumber n) =>
    launchUrl(Uri(scheme: n.sms ? 'sms' : 'tel', path: n.number));

class HelpNumberTile extends StatelessWidget {
  const HelpNumberTile(this.n, {super.key, this.big = false});
  final HelpNumber n;
  final bool big;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: DuomiCard(
          onTap: () => callNumber(n),
          padding: EdgeInsets.all(big ? 20 : 16),
          child: Row(
            children: [
              Container(
                width: big ? 76 : 62,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(color: DuomiColors.peach, borderRadius: BorderRadius.circular(14)),
                child: Text(
                  n.number,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: big ? 22 : 18, fontWeight: FontWeight.w900, color: DuomiColors.terracottaDark),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(n.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    Text(n.detail, style: const TextStyle(color: DuomiColors.inkSoft, fontSize: 13)),
                  ],
                ),
              ),
              Icon(n.sms ? Icons.sms_outlined : Icons.call, color: DuomiColors.terracotta),
            ],
          ),
        ),
      );
}

/// Onglet « Moi » → « Besoin d'aide ».
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text("Besoin d'aide"), actions: const [QuickExitButton()]),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              "Duomi ne remplace pas un professionnel. Si vous êtes en danger ou en détresse, ces numéros sont là pour vous, à tout moment.",
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 20),
            for (final n in helpNumbers) HelpNumberTile(n),
            const SizedBox(height: 12),
            const Text(
              "Si la tristesse, la fatigue ou la perte d'envie durent plus de 2 semaines, parlez-en à votre médecin : ça se soigne.",
              style: TextStyle(color: DuomiColors.inkSoft),
            ),
          ],
        ),
      );
}

/// Bouton « Quitter rapidement » : remplace l'écran par une page neutre.
class QuickExitButton extends StatelessWidget {
  const QuickExitButton({super.key});

  @override
  Widget build(BuildContext context) => TextButton.icon(
        onPressed: () => Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const NeutralScreen()),
          (_) => false,
        ),
        icon: const Icon(Icons.close, size: 18),
        label: const Text('Quitter'),
      );
}

/// Page neutre affichée après « Quitter rapidement ».
class NeutralScreen extends StatelessWidget {
  const NeutralScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(backgroundColor: Colors.white, title: const Text('Notes')),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: const [
            Text('Courses', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            SizedBox(height: 12),
            Text('• Pain\n• Lait\n• Pommes\n• Café\n• Lessive', style: TextStyle(fontSize: 17, height: 1.8)),
          ],
        ),
      );
}

/// Écran privé affiché après les questions de sécurité, selon les réponses.
class SafetyOutcomeScreen extends StatelessWidget {
  const SafetyOutcomeScreen({super.key, required this.outcome, required this.onContinue});
  final SafetyOutcome outcome;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final ag = context.read<AppState>().agreeForMe;
    final (String title, String text, List<HelpNumber> numbers) = switch (outcome) {
      SafetyOutcome.immediate => (
          "Merci de l'avoir dit.",
          ag("Tu n'as pas à traverser ça seul. Des personnes peuvent t'écouter maintenant, gratuitement, à toute heure."),
          [helpNumbers[0], helpNumbers[2]],
        ),
      SafetyOutcome.violence => (
          'Tu mérites de te sentir en sécurité.',
          "Ce que tu décris n'est pas normal, et ce n'est pas de ta faute. Ton partenaire ne verra jamais tes réponses. "
              "Un travail de couple peut aggraver une situation de violence : Duomi ne te proposera donc pas de programme approfondi. "
              "Des professionnels peuvent t'aider, gratuitement et anonymement.",
          [helpNumbers[1], helpNumbers[3], helpNumbers[4]],
        ),
      SafetyOutcome.vigilance => (
          'Ce que tu ressens compte.',
          "Se sentir souvent rabaissé n'est pas normal dans un couple. Tu peux en parler, gratuitement et anonymement. "
              "Le programme reste possible, mais nous te conseillons vivement d'en parler aussi à un professionnel.",
          [helpNumbers[1]],
        ),
      SafetyOutcome.health => (
          'Prends soin de toi.',
          "La fatigue, la tristesse ou l'angoisse qui durent peuvent être les signes d'une dépression, après une naissance ou non. "
              "Ça se soigne : parles-en à ton médecin ou à ta sage-femme.",
          <HelpNumber>[],
        ),
      SafetyOutcome.none => ('', '', <HelpNumber>[]),
    };
    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false, actions: const [QuickExitButton()]),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(ag('🔒 Visible par toi seul'), style: TextStyle(color: DuomiColors.inkSoft, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 14),
            Text(text, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 24),
            for (final n in numbers) HelpNumberTile(n, big: true),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onContinue, child: const Text('Continuer')),
          ],
        ),
      ),
    );
  }
}
