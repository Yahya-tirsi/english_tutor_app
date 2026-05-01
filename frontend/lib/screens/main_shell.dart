// lib/screens/main_shell.dart
// ============================
// Premium floating bottom navigation shell.

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../theme/design_system.dart';
import '../providers/app_state.dart';
import 'tabs/practice_tab.dart';
import 'tabs/progress_tab.dart';
import 'tabs/meetings_tab.dart';
import 'tabs/more_tab.dart';

class MainShell extends StatefulWidget {
  final int initialTab;
  const MainShell({super.key, this.initialTab = 0});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell>
    with SingleTickerProviderStateMixin {
  late int _tab;
  late AnimationController _transCtrl;

  static const _tabs = [
    PracticeTab(), ProgressTab(), MeetingsTab(), MoreTab(),
  ];

  static const _items = [
    _Item(Icons.mic_none_rounded,    Icons.mic_rounded,          'Practice'),
    _Item(Icons.bar_chart_outlined,  Icons.bar_chart_rounded,    'Progress'),
    _Item(Icons.history_outlined,    Icons.history_rounded,      'Meetings'),
    _Item(Icons.more_horiz_outlined, Icons.more_horiz_rounded,   'More'),
  ];

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
    _transCtrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 200));
    context.read<AppState>().load();
  }

  @override
  void dispose() { _transCtrl.dispose(); super.dispose(); }

  void _onTap(int i) {
    if (i == _tab) return;
    _transCtrl.forward(from: 0);
    setState(() => _tab = i);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      extendBody: true,  // content flows behind nav bar
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeIn,
        transitionBuilder: (child, anim) => FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, .04), end: Offset.zero)
                .animate(anim),
            child: child,
          ),
        ),
        child: KeyedSubtree(key: ValueKey(_tab), child: _tabs[_tab]),
      ),
      bottomNavigationBar: _FloatingNav(
        currentIndex: _tab, items: _items, onTap: _onTap),
    );
  }
}

class _Item {
  final IconData icon, activeIcon;
  final String label;
  const _Item(this.icon, this.activeIcon, this.label);
}

class _FloatingNav extends StatelessWidget {
  final int currentIndex;
  final List<_Item> items;
  final ValueChanged<int> onTap;
  const _FloatingNav({required this.currentIndex, required this.items, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return Container(
      height: 72 + bottom,
      margin: EdgeInsets.zero,
      decoration: BoxDecoration(
        color: kBgGlass.withOpacity(.92),
        border: Border(top: BorderSide(color: Colors.white.withOpacity(.08), width: .5)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(.5), blurRadius: 32, offset: const Offset(0, -8)),
          BoxShadow(color: kPurple.withOpacity(.08), blurRadius: 48, offset: const Offset(0, -4)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: items.asMap().entries.map((e) {
            final i = e.key;
            final item = e.value;
            final active = i == currentIndex;
            return Expanded(
              child: GestureDetector(
                onTap: () => onTap(i),
                behavior: HitTestBehavior.opaque,
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutBack,
                    width: active ? 48 : 36,
                    height: active ? 34 : 28,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: active ? const LinearGradient(
                        colors: [kPurple, kPink],
                        begin: Alignment.topLeft, end: Alignment.bottomRight,
                      ) : null,
                      color: active ? null : Colors.transparent,
                      boxShadow: active ? [BoxShadow(
                        color: kPurple.withOpacity(.45),
                        blurRadius: 12, offset: const Offset(0, 4))] : null,
                    ),
                    child: Icon(
                      active ? item.activeIcon : item.icon,
                      size: active ? 20 : 18,
                      color: active ? Colors.white : Colors.white24,
                    ),
                  ),
                  const SizedBox(height: 4),
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 200),
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                      color: active ? kViolet : Colors.white24,
                    ),
                    child: Text(item.label),
                  ),
                ]),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}