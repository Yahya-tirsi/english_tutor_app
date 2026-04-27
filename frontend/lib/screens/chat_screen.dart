// lib/screens/chat_screen.dart
// ==============================
// Core conversation screen with:
//  - WhatsApp-style chat bubbles
//  - Voice recording with visual feedback
//  - TTS audio playback of tutor responses
//  - Grammar correction display

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:avatar_glow/avatar_glow.dart';

import '../models/user_profile.dart';
import '../services/api_service.dart';
import '../main.dart';
import '../widgets/chat_bubble.dart';

// ── Chat message model ──────────────────────────────────────────────────────
class ChatMessage {
  final String id;
  final String text;
  final bool isUser;
  final String? correction;
  final String? vocabularyTip;
  final DateTime timestamp;

  ChatMessage({
    required this.id,
    required this.text,
    required this.isUser,
    this.correction,
    this.vocabularyTip,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, String> toHistoryMap() => {
    'role': isUser ? 'user' : 'assistant',
    'content': text,
  };
}


class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen>
    with SingleTickerProviderStateMixin {
  // ── State ──────────────────────────────────────────────────────────────────
  final List<ChatMessage> _messages = [];
  final ScrollController _scrollController = ScrollController();

  bool _isRecording = false;
  bool _isProcessing = false;
  String _statusText = 'Tap mic to speak';

  // ── Services ───────────────────────────────────────────────────────────────
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();
  String? _recordingPath;

  // ── Animation ──────────────────────────────────────────────────────────────
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _addWelcomeMessage();
  }

  @override
  void dispose() {
    _recorder.dispose();
    _player.dispose();
    _pulseController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ── Welcome message ────────────────────────────────────────────────────────
  void _addWelcomeMessage() {
    final profile = context.read<UserProfileProvider>().profile;
    final tutor = profile.selectedTutor ?? 'emma';
    final Map<String, String> greetings = {
      'emma': '👋 Hi there! I\'m Emma, your English tutor. I\'m so excited to practice with you today! What\'s on your mind? Feel free to talk about anything! 😊',
      'john': 'Hello. I\'m John. Let\'s make this session productive. I\'ll be giving you precise feedback on your grammar and vocabulary. Please speak clearly. What would you like to discuss?',
      'alex': 'Hey! I\'m Alex 👋 Super excited to chat! Don\'t worry about making mistakes — just talk naturally. So... what\'s been going on with you lately? 😄',
    };
    setState(() {
      _messages.add(ChatMessage(
        id: 'welcome',
        text: greetings[tutor] ?? greetings['emma']!,
        isUser: false,
      ));
    });
  }

  // ── Recording ──────────────────────────────────────────────────────────────
  Future<void> _startRecording() async {
    // Request microphone permission
    final status = await Permission.microphone.request();
    if (!status.isGranted) {
      _showSnack('Microphone permission is required to record audio.');
      return;
    }

    final dir = await getTemporaryDirectory();
    _recordingPath = '${dir.path}/recording_${DateTime.now().millisecondsSinceEpoch}.m4a';

    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc, sampleRate: 16000),
      path: _recordingPath!,
    );

    setState(() {
      _isRecording = true;
      _statusText = 'Listening...';
    });
  }

  Future<void> _stopRecording() async {
    final path = await _recorder.stop();
    setState(() {
      _isRecording = false;
      _statusText = 'Processing...';
      _isProcessing = true;
    });

    if (path != null) {
      await _processAudio(File(path));
    }
  }

  // ── Full pipeline: audio → text → GPT → TTS → play ────────────────────────
  Future<void> _processAudio(File audioFile) async {
    final api = context.read<ApiService>();
    final profile = context.read<UserProfileProvider>().profile;
    final tutor = profile.selectedTutor ?? 'emma';

    try {
      // 1. Speech → Text
      setState(() => _statusText = 'Transcribing...');
      final transcript = await api.speechToText(audioFile: audioFile);
      if (transcript.trim().isEmpty) {
        setState(() {
          _statusText = 'Tap mic to speak';
          _isProcessing = false;
        });
        return;
      }

      // Add user message
      final userMsg = ChatMessage(
        id: DateTime.now().toIso8601String(),
        text: transcript,
        isUser: true,
      );
      setState(() => _messages.add(userMsg));
      _scrollToBottom();

      // 2. GPT Chat
      setState(() => _statusText = 'Thinking...');
      final history = _messages
          .where((m) => m.id != 'welcome')
          .map((m) => m.toHistoryMap())
          .toList();

      final chatResponse = await api.chat(
        userText: transcript,
        tutor: tutor,
        level: profile.level,
        interests: profile.interests,
        sessionGoal: profile.sessionGoal,
        history: history,
      );

      // Add tutor message
      final tutorMsg = ChatMessage(
        id: '${DateTime.now().toIso8601String()}_ai',
        text: chatResponse['reply'] as String,
        isUser: false,
        correction: chatResponse['corrections'] as String?,
        vocabularyTip: chatResponse['vocabulary_tip'] as String?,
      );
      setState(() {
        _messages.add(tutorMsg);
        _statusText = 'Playing...';
      });
      _scrollToBottom();

      // 3. Text → Speech
      final audioBytes = await api.textToSpeech(
        text: chatResponse['reply'] as String,
        tutor: tutor,
      );
      await _playAudio(audioBytes);

    } catch (e) {
      _showSnack('Error: ${e.toString().replaceAll('ApiException', '')}');
    } finally {
      setState(() {
        _isProcessing = false;
        _statusText = 'Tap mic to speak';
      });
    }
  }

  Future<void> _playAudio(Uint8List bytes) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/tutor_response.mp3');
    await file.writeAsBytes(bytes);
    await _player.play(DeviceFileSource(file.path));
    // Wait for audio to finish
    await _player.onPlayerComplete.first;
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: const Color(0xFF1E1E2E),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final profile = context.watch<UserProfileProvider>().profile;
    final tutor = profile.selectedTutor ?? 'emma';

    final tutorNames = {'emma': 'Emma', 'john': 'John', 'alex': 'Alex'};
    final tutorEmoji = {'emma': '👩‍🏫', 'john': '👨‍💼', 'alex': '🧑‍🎤'};

    return Scaffold(
      backgroundColor: kPrimaryColor,
      appBar: _buildAppBar(tutorNames[tutor]!, tutorEmoji[tutor]!),
      body: Column(
        children: [
          // ── Message list ─────────────────────────────────────────────────
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                return ChatBubble(
                  message: msg,
                  tutorEmoji: tutorEmoji[tutor]!,
                )
                    .animate(key: ValueKey(msg.id))
                    .fadeIn(duration: 300.ms)
                    .slideY(begin: 0.15, end: 0, duration: 300.ms);
              },
            ),
          ),

          // ── Processing indicator ─────────────────────────────────────────
          if (_isProcessing)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: kGoldColor,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    _statusText,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      color: kTextSecondary,
                    ),
                  ),
                ],
              ),
            ),

          // ── Voice input bar ───────────────────────────────────────────────
          _buildVoiceBar(),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(String tutorName, String emoji) {
    return AppBar(
      backgroundColor: kAccentColor,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded,
            color: kTextSecondary, size: 18),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [kGoldColor, Color(0xFFFF6B6B)],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(emoji, style: const TextStyle(fontSize: 20)),
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tutorName,
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: kTextPrimary,
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Color(0xFF4CAF50),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Online',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      color: kTextSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.more_vert_rounded,
              color: kTextSecondary),
          onPressed: () => _showOptionsSheet(),
        ),
      ],
    );
  }

  Widget _buildVoiceBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      decoration: BoxDecoration(
        color: kAccentColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Status text
          Text(
            _isProcessing ? _statusText : 'Tap & hold to speak',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              color: kTextSecondary,
            ),
          ),

          const SizedBox(width: 20),

          // Mic button with pulsing glow when recording
          AvatarGlow(
            animate: _isRecording,
            glowColor: kGoldColor,
            duration: const Duration(milliseconds: 1500),
            repeat: true,
            child: GestureDetector(
              onTapDown: (_) => !_isProcessing ? _startRecording() : null,
              onTapUp: (_) => _isRecording ? _stopRecording() : null,
              onTapCancel: () => _isRecording ? _stopRecording() : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: _isRecording
                        ? [const Color(0xFFFF6B6B), kGoldColor]
                        : [kGoldColor, const Color(0xFFFF6B6B)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: kGoldColor.withOpacity(_isRecording ? 0.6 : 0.3),
                      blurRadius: _isRecording ? 30 : 15,
                    ),
                  ],
                ),
                child: Icon(
                  _isRecording
                      ? Icons.stop_rounded
                      : Icons.mic_rounded,
                  color: Colors.white,
                  size: 32,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showOptionsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: kAccentColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.swap_horiz_rounded, color: kGoldColor),
              title: Text('Change Tutor',
                  style: GoogleFonts.plusJakartaSans(color: kTextPrimary)),
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).pushReplacementNamed('/tutors');
              },
            ),
            ListTile(
              leading: const Icon(Icons.refresh_rounded, color: kTextSecondary),
              title: Text('New Conversation',
                  style: GoogleFonts.plusJakartaSans(color: kTextPrimary)),
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _messages.clear();
                  _addWelcomeMessage();
                });
              },
            ),
          ],
        ),
      ),
    );
  }
}