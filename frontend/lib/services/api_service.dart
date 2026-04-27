// lib/services/api_service.dart
// ================================
// Handles all HTTP communication with the FastAPI backend.
// Automatically attaches the Firebase ID token to every request.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

// ─── Change this to your deployed backend URL ──────────────────────────────────
const String kBaseUrl = 'http://10.0.2.2:8000';  // Android emulator
// const String kBaseUrl = 'http://localhost:8000';  // iOS simulator
// const String kBaseUrl = 'https://api.yourdomain.com'; // Production


class ApiException implements Exception {
  final int statusCode;
  final String message;
  ApiException(this.statusCode, this.message);

  @override
  String toString() => 'ApiException($statusCode): $message';
}


class ApiService {
  final _client = http.Client();

  // ─── Auth header ─────────────────────────────────────────────────────────────
  Future<Map<String, String>> _authHeaders() async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken(true);
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }

  // ─── Error handling ───────────────────────────────────────────────────────────
  void _checkResponse(http.Response response) {
    if (response.statusCode >= 400) {
      String message;
      try {
        final body = jsonDecode(response.body);
        message = body['detail'] ?? body['error'] ?? 'Unknown error';
      } catch (_) {
        message = response.body;
      }
      throw ApiException(response.statusCode, message);
    }
  }


  // ─── 1. Speech to Text ────────────────────────────────────────────────────────
  /// Sends an audio file to Whisper and returns the transcript.
  Future<String> speechToText({
    required File audioFile,
    String? language,
  }) async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken(true);

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$kBaseUrl/speech-to-text/'),
    );

    request.headers['Authorization'] = 'Bearer $token';
    request.files.add(
      await http.MultipartFile.fromPath(
        'audio',
        audioFile.path,
        contentType: MediaType('audio', 'mpeg'),
      ),
    );
    if (language != null) {
      request.fields['language'] = language;
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    _checkResponse(response);

    final data = jsonDecode(response.body);
    return data['text'] as String;
  }


  // ─── 2. Chat ──────────────────────────────────────────────────────────────────
  /// Sends the user's text to GPT and returns the tutor's reply.
  Future<Map<String, dynamic>> chat({
    required String userText,
    required String tutor,
    required String level,
    required List<String> interests,
    required String sessionGoal,
    List<Map<String, String>> history = const [],
  }) async {
    final headers = await _authHeaders();

    final response = await _client.post(
      Uri.parse('$kBaseUrl/chat/'),
      headers: headers,
      body: jsonEncode({
        'user_text':    userText,
        'tutor':        tutor,
        'level':        level,
        'interests':    interests,
        'session_goal': sessionGoal,
        'history':      history,
      }),
    );

    _checkResponse(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }


  // ─── 3. Text to Speech ────────────────────────────────────────────────────────
  /// Converts text to speech and returns raw audio bytes (MP3).
  Future<Uint8List> textToSpeech({
    required String text,
    required String tutor,
    double? speed,
  }) async {
    final headers = await _authHeaders();

    final response = await _client.post(
      Uri.parse('$kBaseUrl/text-to-speech/'),
      headers: headers,
      body: jsonEncode({
        'text':  text,
        'tutor': tutor,
        if (speed != null) 'speed': speed,
      }),
    );

    _checkResponse(response);
    return response.bodyBytes;
  }


  void dispose() {
    _client.close();
  }
}