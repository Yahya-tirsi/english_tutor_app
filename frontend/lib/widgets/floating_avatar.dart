// lib/widgets/floating_avatar.dart
// ===================================
// Continuously floating tutor avatar with glow and soft shadow.

import 'package:flutter/material.dart';
import '../theme/design_system.dart';

class FloatingAvatar extends StatefulWidget {
  final String assetPath;
  final double size;
  final Color glowColor;
  final double floatHeight;
  final Duration duration;

  const FloatingAvatar({
    super.key,
    required this.assetPath,
    this.size = 130,
    this.glowColor = kPink,
    this.floatHeight = 10,
    this.duration = const Duration(milliseconds: 2800),
  });

  @override
  State<FloatingAvatar> createState() => _FloatingAvatarState();
}

class _FloatingAvatarState extends State<FloatingAvatar>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _float;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.duration)
      ..repeat(reverse: true);
    _float = Tween<double>(begin: 0, end: widget.floatHeight).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _float,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, -_float.value),
        child: child,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Glow blob behind avatar
          Container(
            width: widget.size * 0.85,
            height: widget.size * 0.85,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: widget.glowColor.withOpacity(.45),
                  blurRadius: 48,
                  spreadRadius: 8,
                ),
                BoxShadow(
                  color: kPurple.withOpacity(.3),
                  blurRadius: 32,
                ),
              ],
            ),
          ),

          // Avatar image
          ClipRRect(
            borderRadius: BorderRadius.circular(widget.size * 0.32),
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(widget.size * 0.32),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(.4),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Image.asset(
                widget.assetPath,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [kPurple, kPink],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(widget.size * 0.32),
                  ),
                  child: const Icon(Icons.person_rounded,
                      color: Colors.white70, size: 48),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}