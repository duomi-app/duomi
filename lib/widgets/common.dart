import 'package:material_ui/material_ui.dart';

import '../theme.dart';

class DuomiCard extends StatelessWidget {
  const DuomiCard({super.key, required this.child, this.color, this.onTap, this.padding = const EdgeInsets.all(20)});
  final Widget child;
  final Color? color;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color ?? DuomiColors.card,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: DuomiColors.line),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Petite étiquette au-dessus d'une carte : picto + libellé.
class CardLabel extends StatelessWidget {
  const CardLabel(this.emoji, this.text, {super.key, this.trailing});
  final String emoji;
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text.toUpperCase(),
            style: const TextStyle(
              fontSize: 12,
              letterSpacing: 1.1,
              fontWeight: FontWeight.w800,
              color: DuomiColors.inkSoft,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Écran à défilement avec un bouton en bas, utilisé dans tout le parcours d'inscription.
class StepScaffold extends StatelessWidget {
  const StepScaffold({
    super.key,
    required this.children,
    this.title,
    this.button,
    this.onButton,
    this.secondary,
    this.progress,
  });
  final List<Widget> children;
  final String? title;
  final String? button;
  final VoidCallback? onButton;
  final Widget? secondary;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: title == null ? null : Text(title!),
        bottom: progress == null
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 6,
                      backgroundColor: DuomiColors.peach,
                      color: DuomiColors.terracotta,
                    ),
                  ),
                ),
              ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                    children: children,
                  ),
                ),
              ),
            ),
            if (button != null || secondary != null)
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                    child: Column(
                      children: [
                        if (button != null) FilledButton(onPressed: onButton, child: Text(button!)),
                        ?secondary,
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Bouton de choix (pastille) sélectionnable.
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({super.key, required this.label, required this.selected, required this.onTap, this.emoji});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? emoji;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: selected ? DuomiColors.peach : Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: selected ? DuomiColors.terracotta : DuomiColors.line, width: selected ? 1.6 : 1),
            ),
            child: Row(
              children: [
                if (emoji != null) ...[Text(emoji!, style: const TextStyle(fontSize: 20)), const SizedBox(width: 12)],
                Expanded(child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
                if (selected) const Icon(Icons.check_circle, color: DuomiColors.terracotta),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

const weatherEmojis = ['☀️', '🌤️', '🌧️', '⛈️'];
const weatherLabels = ['Soleil', 'Éclaircies', 'Pluie', 'Orage'];

class WeatherPicker extends StatelessWidget {
  const WeatherPicker({super.key, required this.value, required this.onChanged});
  final int? value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < 4; i++)
          GestureDetector(
            onTap: () => onChanged(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 64,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: value == i ? DuomiColors.peach : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: value == i ? DuomiColors.terracotta : Colors.transparent, width: 1.5),
              ),
              child: Column(
                children: [
                  Text(weatherEmojis[i], style: TextStyle(fontSize: value == i ? 30 : 26)),
                  const SizedBox(height: 4),
                  Text(weatherLabels[i], style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color = DuomiColors.peach, this.textColor = DuomiColors.terracottaDark});
  final String text;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
        child: Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: textColor)),
      );
}
