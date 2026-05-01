// lib/screens/tabs/practice_tab.dart
// Premium Dribbble-style Practice screen
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../theme/design_system.dart';
import '../../widgets/animated_gradient_border.dart';
// REMOVED: import '../../widgets/floating_avatar.dart';
import '../../providers/app_state.dart';
import '../../models/user_profile.dart';
import '../tutor_selection_screen.dart';

class PracticeTab extends StatefulWidget {
  const PracticeTab({super.key});
  @override
  State<PracticeTab> createState() => _PracticeTabState();
}

class _PracticeTabState extends State<PracticeTab> {
  int? _selectedTopicIndex;
  static const _topics = [
    _Topic('Talk about your job',     '💼', [Color(0xFF7B2FBE), Color(0xFF9B59F5)]),
    _Topic('Daily conversation',      '☀️', [Color(0xFFE040C8), Color(0xFFFF6B6B)]),
    _Topic('Speak in public',         '🎤', [Color(0xFFFF6B35), Color(0xFFFF9A3C)]),
    _Topic('Travel & Places',         '✈️', [Color(0xFF00B4DB), Color(0xFF00D4FF)]),
    _Topic('Business English',        '📊', [Color(0xFF1D976C), Color(0xFF38EF7D)]),
    _Topic('Storytelling',            '📖', [Color(0xFFB24592), Color(0xFFF15F79)]),
  ];

  void _launchTutor(String? topic) {
    if (topic != null) context.read<UserProfileProvider>().setSelectedTopic(topic);
    Navigator.of(context).push(PageRouteBuilder(
      pageBuilder: (_, anim, __) => const TutorSelectionScreen(),
      transitionsBuilder: (_, anim, __, child) => SlideTransition(
        position: Tween(begin: const Offset(1, 0), end: Offset.zero)
            .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
        child: child,
      ),
      transitionDuration: const Duration(milliseconds: 380),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final appState  = context.watch<AppState>();
    final user      = FirebaseAuth.instance.currentUser;
    final firstName = (user?.displayName ?? 'Learner').split(' ').first;
    return Scaffold(
      backgroundColor: kBg,
      body: Stack(children: [
        _Bg(),
        SafeArea(child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
              child: _TopBar(firstName: firstName, appState: appState),
            )),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
            SliverToBoxAdapter(child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _HeroCard(onTap: () => _launchTutor(null)),
            )),
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
            SliverToBoxAdapter(child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Choose your conversation', style: kHeadStyle(size: 17))
                    .animate().fadeIn(delay: 400.ms),
                const SizedBox(height: 4),
                Text('for today', style: kBodyStyle(size: 13))
                    .animate().fadeIn(delay: 450.ms),
              ]),
            )),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
            SliverToBoxAdapter(child: SizedBox(
              height: 130,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.only(left: 20, right: 8),
                itemCount: _topics.length,
                itemBuilder: (_, i) => _TopicChip(
                  topic: _topics[i], index: i,
                  isSelected: _selectedTopicIndex == i,
                  onTap: () {
                    setState(() => _selectedTopicIndex = i);
                    Future.delayed(const Duration(milliseconds: 180),
                        () => _launchTutor(_topics[i].label));
                  },
                ),
              ),
            )),
            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        )),
      ]),
    );
  }
}

class _TopBar extends StatelessWidget {
  final String firstName;
  final AppState appState;
  const _TopBar({required this.firstName, required this.appState});
  @override
  Widget build(BuildContext context) => Row(children: [
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Hi, $firstName 👋', style: kDisplayStyle(size: 26))
          .animate().fadeIn(delay: 50.ms).slideX(begin: -.08, end: 0),
      const SizedBox(height: 4),
      Text("Let's speak some English", style: kBodyStyle(size: 13))
          .animate().fadeIn(delay: 120.ms),
    ])),
    const SizedBox(width: 16),
    _DailyRing(appState: appState)
        .animate().fadeIn(delay: 200.ms).scale(begin: const Offset(.8, .8)),
  ]);
}

// ── Hero Card (UPDATED: removed FloatingAvatar, using simple Image) ────────────
class _HeroCard extends StatefulWidget {
  final VoidCallback onTap;
  const _HeroCard({required this.onTap});
  @override
  State<_HeroCard> createState() => _HeroCardState();
}

class _HeroCardState extends State<_HeroCard> with SingleTickerProviderStateMixin {
  late AnimationController _tapCtrl;
  late Animation<double> _scale;
  
  @override
  void initState() {
    super.initState();
    _tapCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 120));
    _scale = Tween(begin: 1.0, end: 0.97)
        .animate(CurvedAnimation(parent: _tapCtrl, curve: Curves.easeOut));
  }
  
  @override
  void dispose() { 
    _tapCtrl.dispose(); 
    super.dispose(); 
  }
  
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scale,
      builder: (_, child) => Transform.scale(scale: _scale.value, child: child),
      child: GestureDetector(
        onTapDown: (_) => _tapCtrl.forward(),
        onTapUp: (_) async { await _tapCtrl.reverse(); widget.onTap(); },
        onTapCancel: () => _tapCtrl.reverse(),
        child: AnimatedGradientBorder(
          borderWidth: 2.5,
          borderRadius: const BorderRadius.all(Radius.circular(28)),
          colors: const [kPurple, kPink, kCoral, kOrange, kCyan, kPurple],
          child: Container(
            height: 192,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.all(Radius.circular(28)),
              gradient: const LinearGradient(
                colors: [Color(0xFF18183A), Color(0xFF0F0F28)],
                begin: Alignment.topLeft, end: Alignment.bottomRight),
              boxShadow: [BoxShadow(
                color: kPurple.withOpacity(.35),
                blurRadius: 40, offset: const Offset(0, 16))],
            ),
            child: Stack(clipBehavior: Clip.none, children: [
              // Inner glow
              Positioned.fill(child: Container(decoration: BoxDecoration(
                borderRadius: const BorderRadius.all(Radius.circular(28)),
                gradient: RadialGradient(
                  center: Alignment.topLeft, radius: 1.2,
                  colors: [kPurple.withOpacity(.18), Colors.transparent]),
              ))),
              // Text section
              Positioned(
                left: 24, 
                top: 28, 
                right: 145,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, 
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: kViolet.withOpacity(.18),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: kViolet.withOpacity(.35))),
                      child: Text('LIVE PRACTICE', style: kLabelStyle(color: kViolet)),
                    ),
                    const SizedBox(height: 14),
                    Text('Start speaking\nnow 🚀', style: kDisplayStyle(size: 21)),
                    const SizedBox(height: 8),
                    Text('Practice your English today', style: kBodyStyle(size: 12)),
                  ],
                ),
              ),
              // Tutor Image - SIMPLE IMAGE (no floating, no background)
              Positioned(
                right: -4, 
                bottom: 0,
                child: SizedBox(
                  width: 150,
                  height: 150,
                  child: Image.asset(
                    'assets/avatars/Emma-tutor-skine.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              // Mic button
              Positioned(
                left: 24, 
                bottom: 22,
                child: _PulsingMicBtn(),
              ),
            ]),
          ),
        ),
      ),
    ).animate().fadeIn(delay: 250.ms, duration: 500.ms).slideY(begin: .06, end: 0, delay: 250.ms);
  }
}

class _PulsingMicBtn extends StatefulWidget {
  @override
  State<_PulsingMicBtn> createState() => _PulsingMicBtnState();
}
class _PulsingMicBtnState extends State<_PulsingMicBtn> with SingleTickerProviderStateMixin {
  late AnimationController _pulse;
  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat(reverse: true);
  }
  @override
  void dispose() { _pulse.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _pulse,
    builder: (_, __) => Container(
      width: 44, height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(colors: [kPink, kCoral],
            begin: Alignment.topLeft, end: Alignment.bottomRight),
        boxShadow: [BoxShadow(
          color: kPink.withOpacity(.3 + _pulse.value * .35),
          blurRadius: 14 + _pulse.value * 14)],
      ),
      child: const Icon(Icons.mic_rounded, color: Colors.white, size: 20),
    ),
  );
}

// ── Daily Ring ─────────────────────────────────────────────────────────────────
class _DailyRing extends StatelessWidget {
  final AppState appState;
  const _DailyRing({required this.appState});
  @override
  Widget build(BuildContext context) {
    final progress = appState.dailyProgress;
    final todayMin = appState.todayMinutes;
    final goalMin  = appState.dailyGoal.minutes;
    return SizedBox(width: 72, height: 72, child: Stack(alignment: Alignment.center, children: [
      CustomPaint(size: const Size(72, 72), painter: _RingPainter(progress: progress)),
      Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text('$todayMin', style: GoogleFonts.spaceGrotesk(
            fontSize: 18, fontWeight: FontWeight.w800, color: kTextHigh)),
        Text('/$goalMin min', style: kLabelStyle(size: 9, color: kTextMid)),
      ]),
    ]));
  }
}
class _RingPainter extends CustomPainter {
  final double progress;
  const _RingPainter({required this.progress});
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width/2, size.height/2);
    final r = size.width/2 - 6;
    canvas.drawCircle(c, r, Paint()
      ..color = Colors.white.withOpacity(.07)
      ..style = PaintingStyle.stroke ..strokeWidth = 5);
    if (progress <= 0) return;
    final paint = Paint()
      ..shader = SweepGradient(
        startAngle: -math.pi/2,
        endAngle: -math.pi/2 + 2*math.pi,
        colors: const [kPurple, kPink, kCoral, kOrange],
      ).createShader(Rect.fromCircle(center: c, radius: r))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5 ..strokeCap = StrokeCap.round;
    canvas.drawArc(Rect.fromCircle(center: c, radius: r),
        -math.pi/2, 2*math.pi*progress, false, paint);
  }
  @override bool shouldRepaint(_RingPainter o) => o.progress != progress;
}

// ── Topic Chip ─────────────────────────────────────────────────────────────────
class _TopicChip extends StatelessWidget {
  final _Topic topic;
  final int index;
  final bool isSelected;
  final VoidCallback onTap;
  const _TopicChip({required this.topic, required this.index,
      required this.isSelected, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 130,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(22)),
        gradient: LinearGradient(
          colors: isSelected ? topic.colors : [kBgCard, kBgGlass],
          begin: Alignment.topLeft, end: Alignment.bottomRight),
        border: Border.all(
          color: isSelected ? topic.colors.first.withOpacity(.6)
              : Colors.white.withOpacity(.06), width: 1.5),
        boxShadow: isSelected ? [BoxShadow(
          color: topic.colors.first.withOpacity(.4),
          blurRadius: 20, offset: const Offset(0, 8))] : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
          Text(topic.emoji, style: const TextStyle(fontSize: 26)),
          Text(topic.label, style: GoogleFonts.spaceGrotesk(
            fontSize: 12, fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : kTextMid, height: 1.3),
            maxLines: 2, overflow: TextOverflow.ellipsis),
        ]),
      ),
    ),
  ).animate(delay: (60*index).ms).fadeIn(duration: 400.ms).slideX(begin: .1, end: 0);
}

class _Bg extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Stack(children: [
    Positioned(top: -120, right: -80, child: _Orb(size: 320, color: kPurple, opacity: .18)),
    Positioned(top: 200, left: -100,  child: _Orb(size: 260, color: kPink, opacity: .12)),
    Positioned(bottom: 100, right: -60, child: _Orb(size: 200, color: kCoral, opacity: .08)),
  ]);
}
class _Orb extends StatelessWidget {
  final double size, opacity;
  final Color color;
  const _Orb({required this.size, required this.color, required this.opacity});
  @override
  Widget build(BuildContext context) => Container(
    width: size, height: size,
    decoration: BoxDecoration(shape: BoxShape.circle,
      gradient: RadialGradient(
        colors: [color.withOpacity(opacity), Colors.transparent])),
  );
}
class _Topic {
  final String label, emoji;
  final List<Color> colors;
  const _Topic(this.label, this.emoji, this.colors);
}