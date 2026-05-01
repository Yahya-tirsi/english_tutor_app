// lib/screens/tabs/progress_tab.dart
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../theme/design_system.dart';
import '../../providers/app_state.dart';
import '../../models/user_profile.dart';

class ProgressTab extends StatelessWidget {
  const ProgressTab({super.key});

  static const _levels = ['A1','A2','B1','B2','C1','C2'];

  String _levelCode(String l) {
    switch (l) {
      case 'beginner':     return 'A1';
      case 'intermediate': return 'B1';
      case 'advanced':     return 'C1';
      default:             return 'A1';
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final profile  = context.watch<UserProfileProvider>().profile;
    final levelCode= _levelCode(profile.level);
    final levelIdx = _levels.indexOf(levelCode).clamp(0, 5);

    return Scaffold(
      backgroundColor: kBg,
      body: Stack(children: [
        // Ambient orbs
        Positioned(top: -80, left: -80,
            child: _Orb(320, kPurple, .12)),
        Positioned(bottom: 200, right: -60,
            child: _Orb(200, kCyan, .08)),

        SafeArea(child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 100),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

            // Header
            Text('Your Progress', style: kDisplayStyle(size: 26))
                .animate().fadeIn(),
            const SizedBox(height: 4),
            Text('Keep going — every minute counts!', style: kBodyStyle())
                .animate().fadeIn(delay: 80.ms),

            const SizedBox(height: 28),

            // ── Level card ────────────────────────────────────────────
            _GlassCard(child: Column(children: [
              Row(children: [
                Text('🎓', style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 10),
                Text('English Level', style: kHeadStyle(size: 15)),
                const Spacer(),
                _Badge(levelCode, kViolet),
              ]),
              const SizedBox(height: 20),

              // Level bubbles
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: _levels.asMap().entries.map((e) {
                  final active = e.key == levelIdx;
                  final passed = e.key < levelIdx;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 38, height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: active ? const LinearGradient(
                        colors: [kPurple, kPink],
                        begin: Alignment.topLeft, end: Alignment.bottomRight) : null,
                      color: active ? null
                          : passed ? kPurple.withOpacity(.2)
                          : Colors.white.withOpacity(.04),
                      border: Border.all(
                        color: active ? Colors.transparent
                            : passed ? kPurple.withOpacity(.4)
                            : Colors.white.withOpacity(.08)),
                      boxShadow: active ? [BoxShadow(
                          color: kPurple.withOpacity(.5), blurRadius: 12)] : null,
                    ),
                    child: Center(child: Text(e.value, style: GoogleFonts.spaceGrotesk(
                      fontSize: 10, fontWeight: FontWeight.w700,
                      color: active ? Colors.white
                          : passed ? kViolet : kTextLow))),
                  );
                }).toList()),

              const SizedBox(height: 16),

              // Progress bar
              ClipRRect(borderRadius: BorderRadius.circular(99),
                child: Container(
                  height: 6,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    color: Colors.white.withOpacity(.06),
                  ),
                  child: FractionallySizedBox(
                    widthFactor: (levelIdx + 0.5) / _levels.length,
                    alignment: Alignment.centerLeft,
                    child: Container(decoration: const BoxDecoration(
                      borderRadius: BorderRadius.all(Radius.circular(99)),
                      gradient: LinearGradient(colors: [kPurple, kPink, kCoral]),
                    )),
                  ),
                ),
              ),

              const SizedBox(height: 10),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('Current: $levelCode', style: kBodyStyle(size: 12, color: kViolet)),
                Text('Goal: C2', style: kBodyStyle(size: 12)),
              ]),
            ])).animate().fadeIn(delay: 150.ms),

            const SizedBox(height: 16),

            // ── Stats row ─────────────────────────────────────────────
            Row(children: [
              Expanded(child: _StatTile(
                label: 'Avg WPM', icon: '⚡',
                value: appState.avgWpm > 0 ? appState.avgWpm.toStringAsFixed(0) : '—',
                color: kCyan, sub: 'words/min')),
              const SizedBox(width: 12),
              Expanded(child: _StatTile(
                label: 'Fillers', icon: '🗣',
                value: '${appState.totalFiller}',
                color: kOrange, sub: 'um, uh...')),
              const SizedBox(width: 12),
              Expanded(child: _StatTile(
                label: 'Sessions', icon: '🎙',
                value: '${appState.totalSessions}',
                color: kPink, sub: 'total')),
            ]).animate().fadeIn(delay: 250.ms),

            const SizedBox(height: 16),

            // ── Weekly chart ──────────────────────────────────────────
            _GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text('This Week', style: kHeadStyle(size: 15)),
                const Spacer(),
                Text('minutes spoken', style: kBodyStyle(size: 11)),
              ]),
              const SizedBox(height: 20),
              _WeekChart(weekStats: appState.weekStats),
            ])).animate().fadeIn(delay: 350.ms),

            const SizedBox(height: 16),

            // ── Insights ──────────────────────────────────────────────
            _GlassCard(child: Column(children: [
              Row(children: [
                Text('Insights ✨', style: kHeadStyle(size: 15)),
              ]),
              const SizedBox(height: 16),
              if (appState.totalSessions == 0)
                _InsightRow('🚀', kPurple,
                    'Start your first conversation to unlock insights!')
              else ...[
                _InsightRow('📈', kPurple,
                    'You\'ve completed ${appState.totalSessions} sessions. Great work!'),
                if (appState.avgWpm > 0) ...[
                  const SizedBox(height: 10),
                  _InsightRow(
                    appState.avgWpm >= 120 ? '🔥' : '⏱', kCyan,
                    appState.avgWpm >= 120
                        ? 'Excellent! ${appState.avgWpm.toStringAsFixed(0)} WPM — above native average.'
                        : 'Your pace: ${appState.avgWpm.toStringAsFixed(0)} WPM. Aim for 120+ WPM.',
                  ),
                ],
                if (appState.totalFiller > 0) ...[
                  const SizedBox(height: 10),
                  _InsightRow('⚠️', kOrange,
                      '${appState.totalFiller} filler words detected. Try replacing "um" with a confident pause.'),
                ],
              ],
            ])).animate().fadeIn(delay: 450.ms),
          ]),
        )),
      ]),
    );
  }
}

class _Orb extends StatelessWidget {
  final double size;
  final Color color;
  final double opacity;
  const _Orb(this.size, this.color, this.opacity);
  @override
  Widget build(BuildContext context) => Container(
    width: size, height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(
        colors: [color.withOpacity(opacity), Colors.transparent])),
  );
}

class _GlassCard extends StatelessWidget {
  final Widget child;
  const _GlassCard({required this.child});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      borderRadius: kRadiusLg,
      color: kBgCard,
      border: Border.all(color: Colors.white.withOpacity(.07)),
      boxShadow: [BoxShadow(
        color: Colors.black.withOpacity(.3), blurRadius: 24, offset: const Offset(0, 8))],
    ),
    child: child,
  );
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge(this.label, this.color);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.withOpacity(.15),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: color.withOpacity(.35))),
    child: Text(label, style: GoogleFonts.spaceGrotesk(
        fontSize: 11, color: color, fontWeight: FontWeight.w700)),
  );
}

class _StatTile extends StatelessWidget {
  final String label, icon, value, sub;
  final Color color;
  const _StatTile({required this.label, required this.icon, required this.value,
      required this.color, required this.sub});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      borderRadius: kRadiusMd,
      color: kBgCard,
      border: Border.all(color: Colors.white.withOpacity(.06)),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(icon, style: const TextStyle(fontSize: 20)),
      const SizedBox(height: 8),
      Text(value, style: GoogleFonts.spaceGrotesk(
          fontSize: 22, fontWeight: FontWeight.w800, color: kTextHigh)),
      Text(label, style: kBodyStyle(size: 10)),
      Text(sub, style: kLabelStyle(size: 9)),
    ]),
  );
}

class _WeekChart extends StatelessWidget {
  final List weekStats;
  const _WeekChart({required this.weekStats});
  @override
  Widget build(BuildContext context) {
    if (weekStats.isEmpty) {
      return Center(child: Text('No data yet', style: kBodyStyle()));
    }
    final maxMin = weekStats.fold<int>(0, (m, s) {
      final mins = (s as dynamic).minutes as int;
      return mins > m ? mins : m;
    });
    final peak = math.max(maxMin, 1);
    final today = DateTime.now();

    return SizedBox(
      height: 110,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: weekStats.map<Widget>((s) {
          final dyn    = s as dynamic;
          final mins   = dyn.minutes as int;
          final frac   = mins / peak;
          final isToday= dyn.day.year == today.year &&
              dyn.day.month == today.month && dyn.day.day == today.day;
          return Column(mainAxisAlignment: MainAxisAlignment.end, children: [
            if (mins > 0) Text('${mins}m', style: kLabelStyle(size: 9)),
            const SizedBox(height: 4),
            AnimatedContainer(
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              width: 26,
              height: math.max(frac * 72, 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                gradient: isToday
                    ? const LinearGradient(
                        colors: [kPurple, kPink],
                        begin: Alignment.bottomCenter, end: Alignment.topCenter)
                    : null,
                color: isToday ? null : mins > 0
                    ? kPurple.withOpacity(.3)
                    : Colors.white.withOpacity(.05),
                boxShadow: isToday ? [BoxShadow(
                    color: kPurple.withOpacity(.5), blurRadius: 10)] : null,
              ),
            ),
            const SizedBox(height: 8),
            Text(dyn.label as String, style: GoogleFonts.inter(
              fontSize: 10,
              color: isToday ? kViolet : kTextLow,
              fontWeight: isToday ? FontWeight.w700 : FontWeight.w400)),
          ]);
        }).toList(),
      ),
    );
  }
}

class _InsightRow extends StatelessWidget {
  final String emoji, text;
  final Color color;
  const _InsightRow(this.emoji, this.color, this.text);
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start, children: [
    Container(
      width: 34, height: 34,
      decoration: BoxDecoration(
        color: color.withOpacity(.12),
        borderRadius: BorderRadius.circular(10)),
      child: Center(child: Text(emoji, style: const TextStyle(fontSize: 16)))),
    const SizedBox(width: 12),
    Expanded(child: Text(text, style: kBodyStyle(size: 13))),
  ]);
}