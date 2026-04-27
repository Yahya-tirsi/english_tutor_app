// lib/widgets/chat_bubble.dart
// ================================
// WhatsApp-style chat bubble supporting user and tutor messages.
// Tutor bubbles can include grammar corrections and vocabulary tips.

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../screens/chat_screen.dart';
import '../main.dart';

class ChatBubble extends StatefulWidget {
  final ChatMessage message;
  final String tutorEmoji;

  const ChatBubble({
    super.key,
    required this.message,
    required this.tutorEmoji,
  });

  @override
  State<ChatBubble> createState() => _ChatBubbleState();
}

class _ChatBubbleState extends State<ChatBubble> {
  bool _showCorrection = false;

  @override
  Widget build(BuildContext context) {
    final isUser = widget.message.isUser;

    return Padding(
      padding: EdgeInsets.only(
        bottom: 12,
        left: isUser ? 48 : 0,
        right: isUser ? 0 : 48,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          // Tutor avatar
          if (!isUser) ...[
            Container(
              width: 36,
              height: 36,
              margin: const EdgeInsets.only(right: 8, bottom: 4),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [kGoldColor, Color(0xFFFF6B6B)],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Text(widget.tutorEmoji,
                    style: const TextStyle(fontSize: 18)),
              ),
            ),
          ],

          // Bubble + extras
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                // Main bubble
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: isUser
                        ? kGoldColor
                        : const Color(0xFF1E2D45),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(isUser ? 18 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.15),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.message.text,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          color: Colors.white,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),

                // Timestamp
                Padding(
                  padding: const EdgeInsets.only(top: 4, left: 4, right: 4),
                  child: Text(
                    _formatTime(widget.message.timestamp),
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10,
                      color: kTextSecondary.withOpacity(0.6),
                    ),
                  ),
                ),

                // Correction & vocabulary cards (tutor only)
                if (!isUser &&
                    (widget.message.correction != null ||
                        widget.message.vocabularyTip != null)) ...[
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: () =>
                        setState(() => _showCorrection = !_showCorrection),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F3460).withOpacity(0.6),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.1),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.auto_fix_high_rounded,
                              size: 13, color: kGoldColor),
                          const SizedBox(width: 6),
                          Text(
                            _showCorrection
                                ? 'Hide feedback'
                                : 'View feedback',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              color: kGoldColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            _showCorrection
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.keyboard_arrow_down_rounded,
                            size: 14,
                            color: kGoldColor,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_showCorrection) ...[
                    const SizedBox(height: 6),
                    if (widget.message.correction != null)
                      _FeedbackCard(
                        icon: '📐',
                        label: 'Correction',
                        text: widget.message.correction!,
                        color: const Color(0xFF4776E6),
                      ),
                    if (widget.message.vocabularyTip != null) ...[
                      const SizedBox(height: 6),
                      _FeedbackCard(
                        icon: '💡',
                        label: 'Vocabulary tip',
                        text: widget.message.vocabularyTip!,
                        color: const Color(0xFF11998E),
                      ),
                    ],
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}


class _FeedbackCard extends StatelessWidget {
  final String icon;
  final String label;
  final String text;
  final Color color;

  const _FeedbackCard({
    required this.icon,
    required this.label,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(icon, style: const TextStyle(fontSize: 13)),
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            text,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              color: kTextPrimary.withOpacity(0.85),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}