import 'package:flutter/material.dart';

const arenaBackground = Color(0xff090d18);
const arenaSurface = Color(0xff111a2b);
const arenaMuted = Color(0xff98a5bf);
const arenaPurple = Color(0xff9675f4);
const arenaBlue = Color(0xff35c7f4);

class ArenaPage extends StatelessWidget {
  const ArenaPage({super.key, required this.title, required this.subtitle, required this.child, this.trailing});
  final String title, subtitle;
  final Widget child;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(constraints.maxWidth < 600 ? 16 : 28, 25, constraints.maxWidth < 600 ? 16 : 28, 34),
    child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1320), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -.5)), const SizedBox(height: 5), Text(subtitle, style: const TextStyle(color: arenaMuted, height: 1.45))])), if (trailing != null) trailing!]),
      const SizedBox(height: 24), child,
    ]))),
  ));
}

class ArenaCard extends StatelessWidget {
  const ArenaCard({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.color});
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  @override
  Widget build(BuildContext context) => Container(padding: padding, decoration: BoxDecoration(color: color ?? arenaSurface, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white.withValues(alpha: .055))), child: child);
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Text(text.toUpperCase(), style: const TextStyle(color: arenaMuted, fontSize: 10, letterSpacing: 1.3, fontWeight: FontWeight.w700));
}
