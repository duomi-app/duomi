import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../onboarding/questionnaire.dart';
import '../game/game.dart';
import '../safety.dart';

class MeScreen extends StatelessWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = Theme.of(context).textTheme;

    Widget tile(String emoji, String title, {String? subtitle, VoidCallback? onTap, Widget? trailing}) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: DuomiCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            onTap: onTap,
            child: Row(
              children: [
                Text(emoji, style: const TextStyle(fontSize: 22)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      if (subtitle != null) Text(subtitle, style: const TextStyle(color: DuomiColors.inkSoft, fontSize: 13)),
                    ],
                  ),
                ),
                trailing ?? (onTap != null ? const Icon(Icons.chevron_right, color: DuomiColors.inkSoft) : const SizedBox()),
              ],
            ),
          ),
        );

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              Text(s.myName, style: t.headlineMedium),
              Text('En couple avec ${s.partnerName}', style: const TextStyle(color: DuomiColors.inkSoft, fontWeight: FontWeight.w700)),
              const SizedBox(height: 20),
              tile('🃏', 'Le premier mois', subtitle: 'Le jeu des nouveaux couples (aperçu)', onTap: () => openGame(context)),
              tile('🔒', 'Mon journal privé', subtitle: s.agreeForMe('Visible par toi seul, jamais partagé'),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const JournalGate()))),
              tile('⏱️', 'Format 10 minutes', subtitle: 'Ajoute la question bonus chaque jour',
                  trailing: Switch(
                    value: s.format10,
                    activeThumbColor: DuomiColors.terracotta,
                    onChanged: (v) => s.update((x) => x.format10 = v),
                  )),
              tile('📝', 'Refaire le questionnaire', subtitle: 'Conseillé tous les 3 mois',
                  onTap: () => Navigator.push(
                      context, MaterialPageRoute(builder: (_) => const QuestionnaireIntroScreen(retake: true)))),
              tile('💳', 'Mon abonnement', subtitle: AppState.demoMode ? 'Version de démonstration : gratuite' : '4,99 € par mois pour le couple'),
              tile('🛟', "Besoin d'aide", subtitle: 'Numéros d\'urgence, à tout moment',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpScreen()))),
              if (AppState.demoMode) ...[
                const SizedBox(height: 20),
                const CardLabel('🧪', 'Outils de démonstration'),
                const SizedBox(height: 10),
                DuomiCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Jour ${s.programDay} du programme', style: const TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                            onPressed: () => s.advanceDays(1),
                            child: const Text('+1 jour'),
                          ),
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                            onPressed: () => s.advanceDays(7),
                            child: const Text('+1 semaine'),
                          ),
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                            onPressed: () => s.advanceDays(28),
                            child: const Text('+1 mois'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: () => showDialog(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: const Text('Tout effacer ?'),
                            content: const Text("L'appli revient à l'écran d'accueil, toutes les réponses sont supprimées."),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
                              TextButton(
                                onPressed: () {
                                  Navigator.pop(context);
                                  s.resetAll();
                                },
                                child: const Text('Tout effacer'),
                              ),
                            ],
                          ),
                        ),
                        child: const Text('Recommencer depuis le début'),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Demande le code du journal (ou le crée la première fois).
class JournalGate extends StatefulWidget {
  const JournalGate({super.key});
  @override
  State<JournalGate> createState() => _JournalGateState();
}

class _JournalGateState extends State<JournalGate> {
  final _pin = TextEditingController();
  bool _open = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    if (_open) return const JournalScreen();
    final creating = s.journalPin == null;
    return StepScaffold(
      title: 'Mon journal privé',
      button: creating ? 'Créer mon code' : 'Ouvrir',
      onButton: _pin.text.length == 4
          ? () {
              if (creating) {
                s.update((x) => x.journalPin = _pin.text);
                setState(() => _open = true);
              } else if (_pin.text == s.journalPin) {
                setState(() => _open = true);
              } else {
                setState(() => _error = 'Code incorrect');
              }
            }
          : null,
      children: [
        const Center(child: Text('🔒', style: TextStyle(fontSize: 56))),
        const SizedBox(height: 14),
        Text(
          creating ? 'Choisis un code à 4 chiffres pour protéger ton journal.' : 'Entre ton code.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _pin,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 4,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 28, letterSpacing: 12),
          decoration: InputDecoration(errorText: _error, counterText: ''),
          onChanged: (_) => setState(() => _error = null),
        ),
      ],
    );
  }
}

class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});
  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  final _text = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Mon journal privé')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextField(
                controller: _text,
                minLines: 3,
                maxLines: 8,
                decoration: const InputDecoration(hintText: "Ce que je ressens aujourd'hui…"),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: _text.text.trim().isEmpty
                    ? null
                    : () {
                        s.update((x) => x.journal.insert(0, {'date': x.todayKey, 'text': _text.text.trim()}));
                        _text.clear();
                      },
                child: const Text('Enregistrer'),
              ),
              const SizedBox(height: 20),
              for (final e in s.journal)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: DuomiCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(DateFormat('d MMMM y', 'fr_FR').format(parseDate(e['date']!)),
                            style: const TextStyle(color: DuomiColors.inkSoft, fontSize: 12, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Text(e['text']!, style: const TextStyle(fontSize: 16)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
