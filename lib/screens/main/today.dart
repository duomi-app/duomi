import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../content/content.dart';
import '../../logic/grammar.dart';
import '../../logic/today.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../onboarding/result.dart';
import '../onboarding/welcome.dart';
import 'answer.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final c = context.read<Content>();
    final plan = buildToday(c, s);
    final t = Theme.of(context).textTheme;
    final date = DateFormat('EEEE d MMMM', 'fr_FR').format(s.today);

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(capitalize(date), style: const TextStyle(color: DuomiColors.inkSoft, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text('Bonjour ${s.myName} 👋', style: t.headlineMedium),
                      ],
                    ),
                  ),
                  if (s.streak > 0) Pill('🔥 ${s.streak} jour${s.streak > 1 ? 's' : ''}'),
                ],
              ),
              const SizedBox(height: 6),
              Text(_contextLine(plan, c), style: const TextStyle(color: DuomiColors.terracottaDark, fontWeight: FontWeight.w700)),
              const SizedBox(height: 18),

              if (plan.finished) ...[
                DuomiCard(
                  color: DuomiColors.peach,
                  child: Text(
                    "🎉 Bravo, vous avez terminé « Retrouver l'élan » ! Vous êtes maintenant en mode Entretien : "
                    "une question par jour et un tête-à-tête par semaine, pour garder l'élan.",
                    style: t.bodyLarge,
                  ),
                ),
                const SizedBox(height: 14),
              ],

              if (!AppState.demoMode && !s.partnerJoined) ...[
                _InviteBanner(s: s),
                const SizedBox(height: 14),
              ],
              if (s.partnerSummary != null && !s.resultSeen) ...[
                DuomiCard(
                  color: DuomiColors.peach,
                  onTap: () {
                    s.update((x) => x.resultSeen = true);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const ResultScreen(retake: true)));
                  },
                  child: Row(
                    children: [
                      const Text('🎉', style: TextStyle(fontSize: 30)),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text('Votre profil de couple est prêt ! Touchez pour le découvrir.',
                            style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
              ..._steps(context, plan, s),
            ],
          ),
        ),
      ),
    );
  }

  /// Les étapes du jour, numérotées, dans l'ordre où les faire.
  List<Widget> _steps(BuildContext context, TodayPlan plan, AppState s) {
    final steps = <(String, bool, Widget)>[
      ('Ma météo du jour', s.weather[s.todayKey]?.mine != null,
          s.weather[s.todayKey]?.mine != null ? _WeatherDone(s: s) : _WeatherCard(s: s)),
      ('La question du jour', s.answers[plan.question.key]?.mine != null,
          _QuestionCard(slot: plan.question, s: s, big: true, progress: plan.weekProgress)),
      if (plan.bonus != null && s.format10)
        ('La question bonus', s.answers[plan.bonus!.key]?.mine != null, _QuestionCard(slot: plan.bonus!, s: s, emoji: '➕')),
      if (plan.thermometerPeriod != null)
        ('Le thermomètre du mois', false, _ThermometerCard(period: plan.thermometerPeriod!, s: s)),
    ];
    final doneCount = steps.where((x) => x.$2).length;
    final allDone = doneCount == steps.length;
    final t = Theme.of(context).textTheme;
    return [
      if (allDone)
        DuomiCard(
          color: DuomiColors.peach,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("🎉 C'est tout pour aujourd'hui !", style: t.titleLarge),
              const SizedBox(height: 6),
              Text(
                s.agreeForMe('Bravo, tu as fait ton moment Duomi. Revenez demain pour la suite. '
                    "Envie d'aller plus loin ? Jetez un œil à l'onglet Défis."),
              ),
            ],
          ),
        )
      else
        Row(
          children: [
            Expanded(
              child: Text('Ton moment du jour · environ 5 minutes',
                  style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            ),
            Pill('$doneCount/${steps.length} fait'),
          ],
        ),
      const SizedBox(height: 14),
      for (final (i, st) in steps.indexed) ...[
        _StepHeader(number: i + 1, title: st.$1, done: st.$2),
        const SizedBox(height: 8),
        st.$3,
        const SizedBox(height: 18),
      ],
      if (!allDone)
        const Text('Les défis et le tête-à-tête de la semaine sont dans l\'onglet Défis.',
            textAlign: TextAlign.center, style: TextStyle(color: DuomiColors.inkSoft)),
    ];
  }

  String _contextLine(TodayPlan p, Content c) {
    if (p.mode == 'elan' && p.week != null) {
      return '${c.elan.emoji} ${c.elan.title} · Semaine ${p.week!.number} · ${p.week!.emoji} ${p.week!.title}';
    }
    return '🌳 Mode Entretien';
  }
}

class _WeatherCard extends StatelessWidget {
  const _WeatherCard({required this.s});
  final AppState s;

  @override
  Widget build(BuildContext context) {
    final w = s.weather[s.todayKey];
    return DuomiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CardLabel('🌦️', 'Ma météo du jour'),
          const SizedBox(height: 12),
          WeatherPicker(value: w?.mine, onChanged: s.setWeather),
          if (w?.partner != null) ...[
            const Divider(height: 26),
            Row(
              children: [
                Text(weatherEmojis[w!.partner!], style: const TextStyle(fontSize: 22)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    w.partner == 3
                        ? '${s.partnerName} traverse une journée difficile. Un petit mot ?'
                        : 'La météo ${deName(s.partnerName)} : ${weatherLabels[w.partner!].toLowerCase()}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Tant que le partenaire n'a pas rejoint : rappeler le code.
class _InviteBanner extends StatelessWidget {
  const _InviteBanner({required this.s});
  final AppState s;

  @override
  Widget build(BuildContext context) => DuomiCard(
        color: DuomiColors.peach,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("💌 ${s.partnerName} n'a pas encore rejoint Duomi",
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('Votre code : ${s.inviteCode}',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 2, color: DuomiColors.terracottaDark)),
            const SizedBox(height: 4),
            Text(s.agreeForMe('Tu peux déjà répondre : tes réponses attendront ${s.partnerName} bien au chaud.'),
                style: const TextStyle(color: DuomiColors.inkSoft)),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: inviteMessage(s)));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Message copié : colle-le dans un SMS ou sur WhatsApp')),
                );
              },
              icon: const Icon(Icons.copy),
              label: const Text("Copier le message d'invitation"),
            ),
          ],
        ),
      );
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({required this.slot, required this.s, this.big = false, this.emoji = '💬', this.progress});
  final QuestionSlot slot;
  final AppState s;
  final bool big;
  final String emoji;
  final (int, int)? progress;

  @override
  Widget build(BuildContext context) {
    final a = s.answers[slot.key];
    final mine = a?.mine != null;
    final theirs = a?.partner != null || s.partnerAnswered.contains(slot.key);
    final (String status, String button) = switch ((mine, theirs)) {
      (false, true) => ('${s.partnerName} a répondu, à ton tour ! 👀', 'Répondre'),
      (false, false) => ('À toi de répondre', 'Répondre'),
      (true, false) => ('Ta réponse est cachée jusqu\'à ce ${queName(s.partnerName)} réponde 🔒', 'Voir'),
      (true, true) => ('Vos deux réponses sont prêtes 💞', 'Découvrir vos réponses'),
    };
    return DuomiCard(
      color: big ? DuomiColors.peach : null,
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AnswerScreen(slot: slot))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardLabel(
            emoji,
            big ? 'Question du jour' : slot.label,
            trailing: big ? Pill(slot.label, color: Colors.white) : null,
          ),
          const SizedBox(height: 14),
          if (slot.locked) const Padding(padding: EdgeInsets.only(bottom: 6), child: Text('🔒 Question intime : tu peux la passer')),
          Text(slot.text, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: big ? 24 : 20)),
          const SizedBox(height: 16),
          Text(status, style: const TextStyle(fontWeight: FontWeight.w700, color: DuomiColors.inkSoft)),
          const SizedBox(height: 12),
          Row(
            children: [
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 46), padding: const EdgeInsets.symmetric(horizontal: 22)),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AnswerScreen(slot: slot))),
                child: Text(button),
              ),
              const Spacer(),
              if (progress != null)
                Text('${progress!.$1}/${progress!.$2} cette semaine',
                    style: const TextStyle(color: DuomiColors.inkSoft, fontWeight: FontWeight.w700)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ThermometerCard extends StatefulWidget {
  const _ThermometerCard({required this.period, required this.s});
  final String period;
  final AppState s;
  @override
  State<_ThermometerCard> createState() => _ThermometerCardState();
}

class _ThermometerCardState extends State<_ThermometerCard> {
  double _value = 5;

  @override
  Widget build(BuildContext context) {
    return DuomiCard(
      color: const Color(0xFFFFF1E6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CardLabel('🌡️', 'Le thermomètre du couple'),
          const SizedBox(height: 10),
          const Text('En ce moment, comment te sens-tu dans notre couple, de 1 à 10 ?',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const Text('Ta note reste secrète jusqu\'à ce que vous ayez répondu tous les deux.',
              style: TextStyle(color: DuomiColors.inkSoft)),
          Slider(
            value: _value,
            min: 1,
            max: 10,
            divisions: 9,
            label: _value.round().toString(),
            activeColor: DuomiColors.terracotta,
            onChanged: (v) => setState(() => _value = v),
          ),
          FilledButton(
            onPressed: () => widget.s.setThermometer(widget.period, _value.round()),
            child: Text('Valider ${_value.round()}/10'),
          ),
        ],
      ),
    );
  }
}

/// Numéro d'étape (ou coche quand c'est fait) + titre.
class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.number, required this.title, required this.done});
  final int number;
  final String title;
  final bool done;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: done ? DuomiColors.sage : DuomiColors.terracotta,
              shape: BoxShape.circle,
            ),
            child: done
                ? const Icon(Icons.check, color: Colors.white, size: 18)
                : Text('$number', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(width: 10),
          Text(title,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: done ? DuomiColors.inkSoft : DuomiColors.ink,
                decoration: done ? TextDecoration.lineThrough : null,
              )),
        ],
      );
}

/// Météo déjà donnée : une ligne compacte, modifiable.
class _WeatherDone extends StatelessWidget {
  const _WeatherDone({required this.s});
  final AppState s;

  @override
  Widget build(BuildContext context) {
    final w = s.weather[s.todayKey]!;
    return DuomiCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Toi ${weatherEmojis[w.mine!]}   ·   ${s.partnerName} ${w.partner == null ? '…' : weatherEmojis[w.partner!]}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
          TextButton(
            onPressed: () => showModalBottomSheet(
              context: context,
              backgroundColor: DuomiColors.cream,
              builder: (ctx) => Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                child: WeatherPicker(
                  value: w.mine,
                  onChanged: (v) {
                    s.setWeather(v);
                    Navigator.pop(ctx);
                  },
                ),
              ),
            ),
            child: const Text('Changer'),
          ),
        ],
      ),
    );
  }
}
