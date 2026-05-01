// lib/screens/tabs/meetings_tab.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../theme/design_system.dart';
import '../../providers/app_state.dart';
import '../../models/app_models.dart';

class MeetingsTab extends StatelessWidget {
  const MeetingsTab({super.key});
  static const _tutorEmoji = {'emma':'👩‍🏫','john':'👨‍💼','alex':'🧑‍🎤'};
  static const _tutorName  = {'emma':'Emma','john':'John','alex':'Alex'};

  @override
  Widget build(BuildContext context) {
    final convs = context.watch<AppState>().conversations;
    return Scaffold(
      backgroundColor: kBg,
      body: Stack(children: [
        Positioned(top: -80, right: -80,
            child: _Orb(280, kPink, .10)),
        SafeArea(child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Meetings', style: kDisplayStyle(size: 26))
                  .animate().fadeIn(),
              const SizedBox(height: 4),
              Text('Your past conversations & feedback', style: kBodyStyle())
                  .animate().fadeIn(delay: 80.ms),
            ]),
          ),
          Expanded(child: convs.isEmpty
              ? _Empty()
              : ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                  itemCount: convs.length,
                  itemBuilder: (ctx, i) => _ConvCard(
                    conv: convs[i],
                    emoji: _tutorEmoji[convs[i].tutorId] ?? '🤖',
                    name:  _tutorName[convs[i].tutorId]  ?? 'Tutor',
                    onTap: () => _showDetail(ctx, convs[i]),
                  ).animate(delay: (40*i).ms).fadeIn().slideY(begin: .08, end: 0),
                )),
        ])),
      ]),
    );
  }

  void _showDetail(BuildContext ctx, ConversationRecord c) =>
      showModalBottomSheet(
        context: ctx, isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _Detail(conv: c));
}

class _Orb extends StatelessWidget {
  final double size, opacity;
  final Color color;
  const _Orb(this.size, this.color, this.opacity);
  @override
  Widget build(BuildContext context) => Container(
    width: size, height: size,
    decoration: BoxDecoration(shape: BoxShape.circle,
      gradient: RadialGradient(
        colors: [color.withOpacity(opacity), Colors.transparent])),
  );
}

class _ConvCard extends StatelessWidget {
  final ConversationRecord conv;
  final String emoji, name;
  final VoidCallback onTap;
  const _ConvCard({required this.conv, required this.emoji,
      required this.name, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: kRadiusMd,
        color: kBgCard,
        border: Border.all(color: Colors.white.withOpacity(.07)),
        boxShadow: [BoxShadow(
            color: Colors.black.withOpacity(.25), blurRadius: 16,
            offset: const Offset(0, 4))],
      ),
      child: Row(children: [
        Container(
          width: 48, height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [kPurple, kPink],
              begin: Alignment.topLeft, end: Alignment.bottomRight)),
          child: Center(child: Text(emoji, style: const TextStyle(fontSize: 22))),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(conv.topic, style: GoogleFonts.spaceGrotesk(
              fontSize: 14, fontWeight: FontWeight.w600, color: kTextHigh),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 3),
          Text('with $name • ${conv.formattedDuration}',
              style: kBodyStyle(size: 12)),
          const SizedBox(height: 3),
          Text(DateFormat('MMM d • HH:mm').format(conv.date),
              style: kLabelStyle(size: 10)),
        ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          if (conv.wpm != null) _Pill('${conv.wpm!.toStringAsFixed(0)} WPM', kCyan),
          const SizedBox(height: 4),
          if (conv.corrections.isNotEmpty)
            _Pill('${conv.corrections.length} fixes', kPink),
        ]),
      ]),
    ),
  );
}

class _Pill extends StatelessWidget {
  final String label;
  final Color color;
  const _Pill(this.label, this.color);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withOpacity(.12),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: color.withOpacity(.3))),
    child: Text(label, style: GoogleFonts.inter(
        fontSize: 10, color: color, fontWeight: FontWeight.w600)),
  );
}

class _Detail extends StatelessWidget {
  final ConversationRecord conv;
  const _Detail({required this.conv});
  @override
  Widget build(BuildContext context) => DraggableScrollableSheet(
    initialChildSize: .75, maxChildSize: .95, minChildSize: .4,
    builder: (_, sc) => Container(
      decoration: const BoxDecoration(
        color: Color(0xFF111128),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      child: Column(children: [
        Container(width: 40, height: 4, margin: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(color: Colors.white24,
                borderRadius: BorderRadius.circular(99))),
        Expanded(child: ListView(controller: sc,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 30), children: [
          Text(conv.topic, style: kDisplayStyle(size: 18)),
          const SizedBox(height: 4),
          Text(DateFormat('EEEE, MMM d • HH:mm').format(conv.date),
              style: kBodyStyle(size: 12)),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(child: _DStat('Duration', conv.formattedDuration, '⏱', kOrange)),
            const SizedBox(width: 10),
            Expanded(child: _DStat('WPM',
                conv.wpm != null ? conv.wpm!.toStringAsFixed(0) : '—', '⚡', kCyan)),
            const SizedBox(width: 10),
            Expanded(child: _DStat('Fillers', '${conv.fillerWords ?? 0}', '🗣', kPink)),
          ]),
          if (conv.summary != null) ...[
            const SizedBox(height: 20),
            _Section('📋 Summary',
                Text(conv.summary!, style: kBodyStyle())),
          ],
          if (conv.corrections.isNotEmpty) ...[
            const SizedBox(height: 16),
            _Section('📐 Corrections', Column(children:
              conv.corrections.asMap().entries.map((e) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(width: 20, height: 20, margin: const EdgeInsets.only(right: 10, top: 1),
                    decoration: BoxDecoration(shape: BoxShape.circle,
                        color: kViolet.withOpacity(.15)),
                    child: Center(child: Text('${e.key+1}',
                        style: GoogleFonts.spaceGrotesk(fontSize: 9,
                            color: kViolet, fontWeight: FontWeight.w700)))),
                  Expanded(child: Text(e.value, style: kBodyStyle(size: 13))),
                ]),
              )).toList())),
          ],
          if (conv.suggestions.isNotEmpty) ...[
            const SizedBox(height: 16),
            _Section('💡 Suggestions', Column(children:
              conv.suggestions.map((s) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(padding: const EdgeInsets.only(right: 8, top: 5),
                      child: Container(width: 5, height: 5,
                          decoration: const BoxDecoration(
                              shape: BoxShape.circle, color: kCyan))),
                  Expanded(child: Text(s, style: kBodyStyle(size: 13))),
                ]),
              )).toList())),
          ],
        ])),
      ]),
    ),
  );
}

class _DStat extends StatelessWidget {
  final String label, value, emoji;
  final Color color;
  const _DStat(this.label, this.value, this.emoji, this.color);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
        borderRadius: kRadiusSm, color: kBgCard),
    child: Column(children: [
      Text(emoji, style: const TextStyle(fontSize: 18)),
      const SizedBox(height: 6),
      Text(value, style: GoogleFonts.spaceGrotesk(
          fontSize: 16, fontWeight: FontWeight.w800, color: kTextHigh)),
      Text(label, style: kLabelStyle(size: 9)),
    ]),
  );
}

class _Section extends StatelessWidget {
  final String label;
  final Widget child;
  const _Section(this.label, this.child);
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity, padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
        borderRadius: kRadiusSm, color: kBgCard),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: kHeadStyle(size: 13)),
      const SizedBox(height: 10),
      child,
    ]),
  );
}

class _Empty extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Text('🎙', style: TextStyle(fontSize: 56)),
      const SizedBox(height: 16),
      Text('No conversations yet', style: kHeadStyle(size: 16)),
      const SizedBox(height: 6),
      Text('Start a call from the Practice tab', style: kBodyStyle()),
    ]),
  );
}