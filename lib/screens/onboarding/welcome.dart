import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../logic/grammar.dart';
import '../../state/app_state.dart';
import '../../sync/firebase_options.dart';
import '../../sync/sync.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'questionnaire.dart';

/// 1. Accueil
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [DuomiColors.peach, DuomiColors.cream],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    const Spacer(flex: 3),
                    const DuomiLogo(size: 96),
                    const SizedBox(height: 18),
                    Text('Duomi', style: t.displaySmall?.copyWith(fontSize: 46)),
                    const SizedBox(height: 10),
                    Text(
                      '5 minutes par jour\npour rester proches.',
                      textAlign: TextAlign.center,
                      style: t.titleLarge?.copyWith(fontWeight: FontWeight.w400, color: DuomiColors.inkSoft),
                    ),
                    const Spacer(flex: 4),
                    FilledButton(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PromisesScreen())),
                      child: const Text('Commencer'),
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: () => _joinWithCode(context),
                      child: const Text("J'ai un code d'invitation"),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _joinWithCode(BuildContext context) {
    if (!AppState.demoMode) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const JoinScreen()));
      return;
    }
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Code d'invitation"),
        content: const Text(
          "Rejoindre son partenaire avec un code fonctionnera dès que l'appli sera connectée en ligne. "
          "Pour l'instant, la version de démonstration simule votre partenaire : appuyez sur « Commencer ».",
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Compris'))],
      ),
    );
  }
}

/// Le logo : deux bulles de conversation qui se chevauchent, dessinées en code.
class DuomiLogo extends StatelessWidget {
  const DuomiLogo({super.key, this.size = 64});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _LogoPainter()),
      );
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final r = s.width * 0.33;
    canvas.drawCircle(Offset(s.width * 0.38, s.height * 0.45), r, Paint()..color = DuomiColors.terracotta);
    canvas.drawCircle(
      Offset(s.width * 0.62, s.height * 0.55),
      r,
      Paint()..color = DuomiColors.peachDeep.withValues(alpha: 0.92),
    );
    final heart = Path();
    final c = Offset(s.width * 0.5, s.height * 0.5);
    final h = s.width * 0.13;
    heart.moveTo(c.dx, c.dy + h * 0.9);
    heart.cubicTo(c.dx - h * 1.6, c.dy - h * 0.2, c.dx - h * 0.6, c.dy - h * 1.3, c.dx, c.dy - h * 0.4);
    heart.cubicTo(c.dx + h * 0.6, c.dy - h * 1.3, c.dx + h * 1.6, c.dy - h * 0.2, c.dx, c.dy + h * 0.9);
    canvas.drawPath(heart, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 2. Les 3 promesses de Duomi
class PromisesScreen extends StatefulWidget {
  const PromisesScreen({super.key});
  @override
  State<PromisesScreen> createState() => _PromisesScreenState();
}

class _PromisesScreenState extends State<PromisesScreen> {
  final _ctrl = PageController();
  int _page = 0;

  static const _promises = [
    ('🔒', 'Des réponses cachées', "Chacun répond de son côté. Vous découvrez la réponse de l'autre seulement quand vous avez tous les deux répondu."),
    ('⏱️', '5 minutes par jour', "Une question, une météo des émotions, un petit défi. Et une fois par semaine, un vrai tête-à-tête."),
    ('🤍', 'Rien que pour vous deux', "Vos réponses ne sont jamais vendues ni partagées. Votre journal privé reste à vous, même pour votre partenaire."),
  ];

  @override
  Widget build(BuildContext context) {
    final last = _page == _promises.length - 1;
    return StepScaffold(
      button: last ? 'Créer mon profil' : 'Suivant',
      onButton: () => last
          ? Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()))
          : _ctrl.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut),
      children: [
        SizedBox(
          height: 420,
          child: PageView(
            controller: _ctrl,
            onPageChanged: (p) => setState(() => _page = p),
            children: [
              for (final p in _promises)
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 120,
                      height: 120,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(color: DuomiColors.peach, shape: BoxShape.circle),
                      child: Text(p.$1, style: const TextStyle(fontSize: 54)),
                    ),
                    const SizedBox(height: 28),
                    Text(p.$2, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 14),
                    Text(p.$3, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
                  ],
                ),
            ],
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < _promises.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.all(4),
                width: i == _page ? 22 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: i == _page ? DuomiColors.terracotta : DuomiColors.peachDeep,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// 3. Mon profil
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final _name = TextEditingController(text: context.read<AppState>().myName);
  Pronoun? _pronoun;

  @override
  Widget build(BuildContext context) {
    final ok = _name.text.trim().isNotEmpty && _pronoun != null;
    return StepScaffold(
      title: 'Mon profil',
      progress: 0.2,
      button: 'Continuer',
      onButton: ok
          ? () {
              context.read<AppState>().update((s) {
                s.myName = _name.text.trim();
                s.myPronoun = _pronoun!;
              });
              Navigator.push(context, MaterialPageRoute(builder: (_) => const CoupleScreen()));
            }
          : null,
      children: [
        Text('Comment tu t\'appelles ?', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 14),
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Ton prénom'),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 28),
        Text('Comment veux-tu qu\'on s\'adresse à toi ?', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 6),
        const Text('Pour accorder les questions : « Te sens-tu aimé ? » ou « Te sens-tu aimée ? »',
            style: TextStyle(color: DuomiColors.inkSoft)),
        const SizedBox(height: 14),
        ChoiceTile(label: 'Au masculin', selected: _pronoun == Pronoun.il, onTap: () => setState(() => _pronoun = Pronoun.il)),
        ChoiceTile(label: 'Au féminin', selected: _pronoun == Pronoun.elle, onTap: () => setState(() => _pronoun = Pronoun.elle)),
      ],
    );
  }
}

/// 4. Notre couple
class CoupleScreen extends StatefulWidget {
  const CoupleScreen({super.key});
  @override
  State<CoupleScreen> createState() => _CoupleScreenState();
}

class _CoupleScreenState extends State<CoupleScreen> {
  String? _duration;
  bool? _kids;
  String? _youngest;
  bool _pregnant = false;
  String _event = 'aucun';

  static const _durations = {
    '<1': "Moins d'un an",
    '1-3': 'De 1 à 3 ans',
    '3-10': 'De 3 à 10 ans',
    '>10': 'Plus de 10 ans',
  };
  static const _ages = {'<1': "Moins d'un an", '1-3': '1 à 3 ans', '3-10': '3 à 10 ans', '>10': 'Plus de 10 ans'};
  static const _events = {
    'aucun': ('✨', 'Rien de particulier'),
    'infidelite': ('💔', 'Une infidélité'),
    'demenagement': ('📦', 'Un déménagement'),
    'deuil': ('🕯️', 'Un deuil'),
    'emploi': ('💼', "Une perte d'emploi"),
  };

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final ok = _duration != null && _kids != null && (_kids == false || _youngest != null);
    return StepScaffold(
      title: 'Notre couple',
      progress: 0.4,
      button: 'Continuer',
      onButton: ok
          ? () {
              context.read<AppState>().update((s) {
                s.relationshipStart = _duration;
                s.hasKids = _kids!;
                s.youngestAge = _kids! ? _youngest : null;
                s.pregnant = _pregnant;
                s.recentEvent = _event;
              });
              Navigator.push(context, MaterialPageRoute(builder: (_) => const InviteScreen()));
            }
          : null,
      children: [
        Text('Depuis combien de temps êtes-vous ensemble ?', style: t.headlineSmall),
        const SizedBox(height: 14),
        for (final e in _durations.entries)
          ChoiceTile(label: e.value, selected: _duration == e.key, onTap: () => setState(() => _duration = e.key)),
        const SizedBox(height: 22),
        Text('Avez-vous des enfants ?', style: t.headlineSmall),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(child: ChoiceTile(label: 'Oui', selected: _kids == true, onTap: () => setState(() => _kids = true))),
            const SizedBox(width: 10),
            Expanded(child: ChoiceTile(label: 'Non', selected: _kids == false, onTap: () => setState(() => _kids = false))),
          ],
        ),
        if (_kids == true) ...[
          const SizedBox(height: 8),
          const Text('Âge du plus jeune', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in _ages.entries)
                ChoiceChip(
                  label: Text(e.value),
                  selected: _youngest == e.key,
                  selectedColor: DuomiColors.peach,
                  onSelected: (_) => setState(() => _youngest = e.key),
                ),
            ],
          ),
        ],
        const SizedBox(height: 14),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Une grossesse est en cours', style: TextStyle(fontWeight: FontWeight.w700)),
          value: _pregnant,
          activeThumbColor: DuomiColors.terracotta,
          onChanged: (v) => setState(() => _pregnant = v),
        ),
        const SizedBox(height: 14),
        Text('Un événement important ces derniers mois ?', style: t.headlineSmall),
        const SizedBox(height: 14),
        for (final e in _events.entries)
          ChoiceTile(
            emoji: e.value.$1,
            label: e.value.$2,
            selected: _event == e.key,
            onTap: () => setState(() => _event = e.key),
          ),
      ],
    );
  }
}

/// Le message à envoyer au partenaire (SMS, WhatsApp…).
String inviteMessage(AppState s) {
  final link = appUrl.isEmpty
      ? ''
      : "\nL'appli : $appUrl (sur iPhone : ouvre le lien dans Safari, puis Partager → « Sur l'écran d'accueil »)";
  return "${s.myName} t'invite sur Duomi 💞 5 minutes par jour pour prendre soin de nous.\n"
      "Choisis « J'ai un code d'invitation » et tape : ${s.inviteCode}$link";
}

/// 5. Inviter mon partenaire
class InviteScreen extends StatefulWidget {
  const InviteScreen({super.key});
  @override
  State<InviteScreen> createState() => _InviteScreenState();
}

class _InviteScreenState extends State<InviteScreen> {
  final _name = TextEditingController();
  Pronoun? _pronoun;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final code = state.ensureInviteCode();
    final message = inviteMessage(state);
    final ok = _name.text.trim().isNotEmpty && _pronoun != null;
    return StepScaffold(
      title: 'Inviter mon partenaire',
      progress: 0.6,
      button: 'Continuer',
      onButton: ok && !_busy
          ? () async {
              state.update((s) {
                s.partnerName = _name.text.trim();
                s.partnerPronoun = _pronoun!;
              });
              if (!AppState.demoMode && state.coupleId == null) {
                setState(() => _busy = true);
                try {
                  await Sync.instance!.createCouple();
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Connexion impossible. Vérifie ton internet et réessaie.')),
                    );
                  }
                  return;
                } finally {
                  if (mounted) setState(() => _busy = false);
                }
              }
              if (context.mounted) {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const QuestionnaireIntroScreen()));
              }
            }
          : null,
      children: [
        Text('Duomi se vit à deux 💞', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        const Text('Envoie ce code à ton partenaire : il suffira de le saisir en installant l\'appli.'),
        const SizedBox(height: 18),
        DuomiCard(
          color: DuomiColors.peach,
          child: Column(
            children: [
              const Text("CODE D'INVITATION", style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
              const SizedBox(height: 8),
              Text(code, style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w900, letterSpacing: 6, color: DuomiColors.terracottaDark)),
              const SizedBox(height: 4),
              const Text('Valable 7 jours', style: TextStyle(color: DuomiColors.inkSoft, fontSize: 13)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: message));
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Message copié : colle-le dans un SMS ou sur WhatsApp')));
          },
          icon: const Icon(Icons.copy),
          label: const Text("Copier le message d'invitation"),
        ),
        const SizedBox(height: 26),
        const Divider(),
        const SizedBox(height: 18),
        Text('Comment s\'appelle ton partenaire ?', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Son prénom'),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: ChoiceTile(label: 'Il', selected: _pronoun == Pronoun.il, onTap: () => setState(() => _pronoun = Pronoun.il))),
            const SizedBox(width: 10),
            Expanded(child: ChoiceTile(label: 'Elle', selected: _pronoun == Pronoun.elle, onTap: () => setState(() => _pronoun = Pronoun.elle))),
          ],
        ),
        if (AppState.demoMode)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              '🧪 Version de démonstration : ton partenaire sera simulé et répondra tout seul.',
              style: TextStyle(color: DuomiColors.inkSoft, fontSize: 13),
            ),
          ),
      ],
    );
  }
}

/// Rejoindre son partenaire avec le code reçu.
class JoinScreen extends StatefulWidget {
  const JoinScreen({super.key});
  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends State<JoinScreen> {
  final _code = TextEditingController();
  final _name = TextEditingController();
  Pronoun? _pronoun;
  bool _busy = false;
  String? _error;

  Future<void> _join() async {
    final state = context.read<AppState>();
    setState(() {
      _busy = true;
      _error = null;
    });
    state.update((s) {
      s.myName = _name.text.trim();
      s.myPronoun = _pronoun!;
    });
    final error = await Sync.instance!.joinCouple(_code.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
    if (error == null) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const QuestionnaireIntroScreen()),
        (r) => r.isFirst,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final ok = _code.text.trim().length >= 6 && _name.text.trim().isNotEmpty && _pronoun != null;
    return StepScaffold(
      title: 'Rejoindre mon partenaire',
      button: _busy ? 'Connexion…' : 'Rejoindre',
      onButton: ok && !_busy ? _join : null,
      children: [
        Text("Le code d'invitation", style: t.headlineSmall),
        const SizedBox(height: 6),
        const Text('Ton partenaire l\'a reçu en créant votre couple : 6 lettres ou chiffres.',
            style: TextStyle(color: DuomiColors.inkSoft)),
        const SizedBox(height: 12),
        TextField(
          controller: _code,
          textCapitalization: TextCapitalization.characters,
          textAlign: TextAlign.center,
          maxLength: 6,
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: 6),
          decoration: InputDecoration(hintText: 'ABC123', counterText: '', errorText: _error, errorMaxLines: 4),
          onChanged: (_) => setState(() => _error = null),
        ),
        const SizedBox(height: 24),
        Text('Comment tu t\'appelles ?', style: t.headlineSmall),
        const SizedBox(height: 12),
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Ton prénom'),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 24),
        Text('Comment veux-tu qu\'on s\'adresse à toi ?', style: t.headlineSmall),
        const SizedBox(height: 12),
        ChoiceTile(label: 'Au masculin', selected: _pronoun == Pronoun.il, onTap: () => setState(() => _pronoun = Pronoun.il)),
        ChoiceTile(label: 'Au féminin', selected: _pronoun == Pronoun.elle, onTap: () => setState(() => _pronoun = Pronoun.elle)),
      ],
    );
  }
}
