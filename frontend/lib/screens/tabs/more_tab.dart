// lib/screens/tabs/more_tab.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../theme/design_system.dart';
import '../../providers/app_state.dart';
import '../../models/app_models.dart';
import '../../models/user_profile.dart';
import '../../services/auth_service.dart';

class MoreTab extends StatelessWidget {
  const MoreTab({super.key});

  @override
  Widget build(BuildContext context) {
    final user     = FirebaseAuth.instance.currentUser;
    final name     = user?.displayName ?? 'Learner';
    final email    = user?.email ?? '';
    final appState = context.watch<AppState>();
    final profile  = context.watch<UserProfileProvider>().profile;

    return Scaffold(
      backgroundColor: kBg,
      body: Stack(children: [
        Positioned(top: -60, right: -60, child: _Orb(260, kPurple, .10)),
        SafeArea(child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 100),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

            // Profile card
            _ProfileCard(name: name, email: email, level: profile.level)
                .animate().fadeIn(),

            const SizedBox(height: 28),

            _SectionLabel('🎓 My Education'),
            const SizedBox(height: 10),
            _EducCard(profile: profile).animate().fadeIn(delay: 80.ms),

            const SizedBox(height: 22),
            _SectionLabel('🔔 Reminders'),
            const SizedBox(height: 10),
            _NotifCard(
              prefs: appState.notifPrefs,
              onChanged: (p) => context.read<AppState>().setNotifPrefs(p),
            ).animate().fadeIn(delay: 130.ms),

            const SizedBox(height: 22),
            _SectionLabel('🎯 Daily Goal'),
            const SizedBox(height: 10),
            _GoalCard(
              current: appState.dailyGoal,
              onSelect: (g) => context.read<AppState>().setDailyGoal(g),
            ).animate().fadeIn(delay: 180.ms),

            const SizedBox(height: 22),
            _SectionLabel('🧠 Personalization'),
            const SizedBox(height: 10),
            _Card(child: Column(children: [
              _Row(Icons.school_outlined, 'Update English level',
                  () => Navigator.of(context).pushNamed('/level')),
              _Div(),
              _Row(Icons.interests_outlined, 'Update interests',
                  () => Navigator.of(context).pushNamed('/interests')),
              _Div(),
              _Row(Icons.flag_outlined, 'Update learning goal',
                  () => Navigator.of(context).pushNamed('/goal')),
            ])).animate().fadeIn(delay: 230.ms),

            const SizedBox(height: 22),
            _SectionLabel('⚙️ Settings'),
            const SizedBox(height: 10),
            _Card(child: Column(children: [
              _Row(Icons.person_outline_rounded, 'Change display name',
                  () => _changeName(context)),
              _Div(),
              _Row(Icons.logout_rounded, 'Sign out', () async {
                await context.read<AuthService>().signOut();
                await context.read<UserProfileProvider>().clearAll();
                if (context.mounted)
                  Navigator.of(context).pushReplacementNamed('/login');
              }, color: const Color(0xFFFF6B6B)),
              _Div(),
              _Row(Icons.delete_outline_rounded, 'Delete account',
                  () => _deleteAccount(context),
                  color: const Color(0xFFFF6B6B)),
            ])).animate().fadeIn(delay: 280.ms),
          ]),
        )),
      ]),
    );
  }

  void _changeName(BuildContext context) {
    final ctrl = TextEditingController(
        text: FirebaseAuth.instance.currentUser?.displayName ?? '');
    showDialog(context: context, builder: (_) => AlertDialog(
      backgroundColor: kBgCard,
      title: Text('Change name', style: kHeadStyle(size: 16)),
      content: TextField(
        controller: ctrl,
        style: GoogleFonts.inter(color: kTextHigh),
        decoration: InputDecoration(
          hintText: 'Your name', hintStyle: kBodyStyle(),
          enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.white12)),
          focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: kViolet))),
      ),
      actions: [
        TextButton(child: Text('Cancel', style: kBodyStyle()),
            onPressed: () => Navigator.pop(context)),
        TextButton(
          child: Text('Save', style: GoogleFonts.inter(
              color: kViolet, fontWeight: FontWeight.w600)),
          onPressed: () async {
            await FirebaseAuth.instance.currentUser
                ?.updateDisplayName(ctrl.text.trim());
            if (context.mounted) Navigator.pop(context);
          }),
      ],
    ));
  }

  void _deleteAccount(BuildContext context) => showDialog(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: kBgCard,
      title: Text('Delete account?',
          style: kHeadStyle(size: 16).copyWith(color: const Color(0xFFFF6B6B))),
      content: Text('This is permanent and cannot be undone.', style: kBodyStyle()),
      actions: [
        TextButton(child: Text('Cancel', style: kBodyStyle()),
            onPressed: () => Navigator.pop(context)),
        TextButton(
          child: Text('Delete', style: GoogleFonts.inter(
              color: const Color(0xFFFF6B6B), fontWeight: FontWeight.w700)),
          onPressed: () async {
            await FirebaseAuth.instance.currentUser?.delete();
            await context.read<UserProfileProvider>().clearAll();
            if (context.mounted) {
              Navigator.pop(context);
              Navigator.of(context).pushReplacementNamed('/login');
            }
          }),
      ],
    ),
  );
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

class _ProfileCard extends StatelessWidget {
  final String name, email, level;
  const _ProfileCard({required this.name, required this.email, required this.level});
  String _lvl(String l) {
    switch (l) {
      case 'beginner': return 'Beginner (A1-A2)';
      case 'intermediate': return 'Intermediate (B1-B2)';
      case 'advanced': return 'Advanced (C1+)';
      default: return l;
    }
  }
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      borderRadius: kRadiusLg,
      gradient: const LinearGradient(
        colors: [Color(0xFF1E1040), Color(0xFF0F0F28)],
        begin: Alignment.topLeft, end: Alignment.bottomRight),
      border: Border.all(color: kPurple.withOpacity(.3)),
      boxShadow: [BoxShadow(
        color: kPurple.withOpacity(.2), blurRadius: 32, offset: const Offset(0, 8))],
    ),
    child: Row(children: [
      Container(
        width: 56, height: 56,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            colors: [kPurple, kPink],
            begin: Alignment.topLeft, end: Alignment.bottomRight)),
        child: Center(child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: GoogleFonts.spaceGrotesk(
            fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white))),
      ),
      const SizedBox(width: 16),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(name, style: kHeadStyle(size: 18)),
        Text(email, style: kBodyStyle(size: 12)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: kViolet.withOpacity(.15),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kViolet.withOpacity(.35))),
          child: Text(_lvl(level), style: kLabelStyle(color: kViolet)),
        ),
      ])),
    ]),
  );
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);
  @override
  Widget build(BuildContext context) =>
      Text(text, style: kHeadStyle(size: 14));
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity, padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      borderRadius: kRadiusLg, color: kBgCard,
      border: Border.all(color: Colors.white.withOpacity(.07)),
    ),
    child: child,
  );
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
  const _Row(this.icon, this.label, this.onTap, {this.color});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    behavior: HitTestBehavior.opaque,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(children: [
        Icon(icon, color: color ?? kTextMid, size: 20),
        const SizedBox(width: 14),
        Expanded(child: Text(label, style: kBodyStyle(size: 14,
            color: color ?? kTextHigh))),
        Icon(Icons.arrow_forward_ios_rounded,
            size: 12, color: color ?? Colors.white12),
      ]),
    ),
  );
}

class _Div extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Divider(height: 1, color: Colors.white.withOpacity(.05));
}

class _EducCard extends StatelessWidget {
  final UserProfile profile;
  const _EducCard({required this.profile});
  @override
  Widget build(BuildContext context) => _Card(child: Column(
    crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [
      const Text('📚', style: TextStyle(fontSize: 18)),
      const SizedBox(width: 10),
      Text('Learning Path', style: kHeadStyle(size: 14)),
    ]),
    const SizedBox(height: 14),
    if (profile.interests.isNotEmpty) ...[
      Text('Topics:', style: kBodyStyle(size: 11)),
      const SizedBox(height: 6),
      Wrap(spacing: 6, runSpacing: 6,
        children: profile.interests.map((t) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: kHighlightColor.withOpacity(.5),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(.08))),
          child: Text(t[0].toUpperCase()+t.substring(1),
              style: kBodyStyle(size: 11, color: kTextHigh)),
        )).toList()),
      const SizedBox(height: 10),
    ],
    Text('Goal: ${profile.sessionGoal[0].toUpperCase()}${profile.sessionGoal.substring(1)}',
        style: kBodyStyle(size: 12)),
  ]));
}

class _NotifCard extends StatefulWidget {
  final NotificationPrefs prefs;
  final ValueChanged<NotificationPrefs> onChanged;
  const _NotifCard({required this.prefs, required this.onChanged});
  @override
  State<_NotifCard> createState() => _NotifCardState();
}
class _NotifCardState extends State<_NotifCard> {
  late NotificationPrefs _local;
  @override
  void initState() { super.initState(); _local = widget.prefs; }
  @override
  void didUpdateWidget(_NotifCard o) { super.didUpdateWidget(o); _local = widget.prefs; }
  void _update(NotificationPrefs p) { setState(() => _local = p); widget.onChanged(p); }
  static const _days = ['M','T','W','T','F','S','S'];
  @override
  Widget build(BuildContext context) => _Card(child: Column(
    crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [
      const Text('🔔', style: TextStyle(fontSize: 16)),
      const SizedBox(width: 10),
      Expanded(child: Text('Daily reminder', style: kBodyStyle(size: 14, color: kTextHigh))),
      Switch(value: _local.enabled, activeColor: kViolet,
          onChanged: (v) => _update(_local.copyWith(enabled: v))),
    ]),
    if (_local.enabled) ...[
      const SizedBox(height: 16),
      GestureDetector(
        onTap: () async {
          final t = await showTimePicker(
            context: context,
            initialTime: TimeOfDay(hour: _local.hour, minute: _local.minute),
            builder: (ctx, child) => Theme(
              data: ThemeData.dark().copyWith(
                  colorScheme: const ColorScheme.dark(primary: kViolet)),
              child: child!),
          );
          if (t != null) _update(_local.copyWith(hour: t.hour, minute: t.minute));
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
              borderRadius: kRadiusSm, color: kBg),
          child: Row(children: [
            const Icon(Icons.access_time_rounded, color: kViolet, size: 18),
            const SizedBox(width: 12),
            Text('${_local.hour.toString().padLeft(2,'0')}:${_local.minute.toString().padLeft(2,'0')}',
                style: GoogleFonts.spaceGrotesk(
                    fontSize: 22, fontWeight: FontWeight.w700, color: kTextHigh)),
            const Spacer(),
            Text('tap to change', style: kLabelStyle(size: 10)),
          ]),
        ),
      ),
      const SizedBox(height: 14),
      Text('Repeat on:', style: kBodyStyle(size: 11)),
      const SizedBox(height: 8),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(7, (i) {
          final wd = i + 1;
          final sel = _local.days.contains(wd);
          return GestureDetector(
            onTap: () {
              final days = List<int>.from(_local.days);
              sel ? days.remove(wd) : days.add(wd);
              _update(_local.copyWith(days: days));
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 36, height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: sel ? const LinearGradient(
                  colors: [kPurple, kPink],
                  begin: Alignment.topLeft, end: Alignment.bottomRight) : null,
                color: sel ? null : kBg,
                border: Border.all(
                  color: sel ? Colors.transparent : Colors.white.withOpacity(.1)),
                boxShadow: sel ? [BoxShadow(
                    color: kPurple.withOpacity(.4), blurRadius: 10)] : null,
              ),
              child: Center(child: Text(_days[i], style: GoogleFonts.spaceGrotesk(
                fontSize: 11, fontWeight: FontWeight.w700,
                color: sel ? Colors.white : kTextLow))),
            ),
          );
        }),
      ),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: kViolet.withOpacity(.08),
          borderRadius: kRadiusSm,
          border: Border.all(color: kViolet.withOpacity(.2))),
        child: Row(children: [
          const Icon(Icons.alarm_rounded, color: kViolet, size: 14),
          const SizedBox(width: 8),
          Text(_local.nextReminderLabel,
              style: kBodyStyle(size: 12, color: kViolet)),
        ]),
      ),
    ],
  ]));
}

class _GoalCard extends StatelessWidget {
  final DailyGoal current;
  final ValueChanged<DailyGoal> onSelect;
  const _GoalCard({required this.current, required this.onSelect});
  static const _colors = [kCyan, kViolet, kOrange, kPink];
  static const _emojis = ['😌', '💪', '🔥', '⚡'];
  @override
  Widget build(BuildContext context) => _Card(child: Column(children:
    DailyGoal.presets.asMap().entries.map((e) {
      final goal = e.value;
      final sel  = goal.minutes == current.minutes;
      final col  = _colors[e.key];
      return GestureDetector(
        onTap: () => onSelect(goal),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: kRadiusMd,
            color: sel ? col.withOpacity(.1) : kBg,
            border: Border.all(
              color: sel ? col : Colors.white.withOpacity(.06),
              width: sel ? 1.5 : 1),
            boxShadow: sel ? [BoxShadow(
                color: col.withOpacity(.2), blurRadius: 12)] : null,
          ),
          child: Row(children: [
            Text(_emojis[e.key], style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 12),
            Text('${goal.minutes} min', style: GoogleFonts.spaceGrotesk(
              fontSize: 16, fontWeight: FontWeight.w700,
              color: sel ? col : kTextHigh)),
            const SizedBox(width: 10),
            Expanded(child: Text(goal.label, style: kBodyStyle(size: 13))),
            if (sel) Icon(Icons.check_circle_rounded, color: col, size: 20),
          ]),
        ),
      );
    }).toList()));
}

const kHighlightColor = Color(0xFF0F3460);