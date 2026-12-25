import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class AiService {
  AiService({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  static const String _url =
      'https://openrouter.ai/api/v1/chat/completions';

  static const String _apiKey = ApiConfig.openRouterApiKey;

  static const String _model = ApiConfig.openRouterModel;

  Future<String> sendMessage(
    String message, {
    List<Map<String, String>>? context,
  }) async {
    if (_apiKey.isEmpty ||
        _apiKey == 'PASTE_YOUR_API_KEY_HERE') {
      throw const AiException(
        'OpenRouter API key is not configured.',
      );
    }

    try {
      final messages = <Map<String, String>>[
        {
          'role': 'system',
          'content':
              'You are AI Student Assistant, a helpful, intelligent '
              'and friendly academic assistant. Explain concepts '
              'clearly, help students solve problems step by step, '
              'and provide accurate educational guidance.',
        },
        if (context != null) ...context,
        {
          'role': 'user',
          'content': message,
        },
      ];

      final response = await _client
          .post(
            Uri.parse(_url),
            headers: {
              'Authorization': 'Bearer $_apiKey',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'model': _model,
              'messages': messages,
              'temperature': 0.7,
              'max_tokens': 1500,
            }),
          )
          .timeout(const Duration(seconds: 45));

      final data = jsonDecode(response.body);

      if (response.statusCode != 200) {
        final error = data is Map ? data['error'] : null;

        final errorMessage = error is Map
            ? error['message']?.toString()
            : null;

        throw AiException(
          errorMessage ??
              'AI request failed (${response.statusCode}).',
        );
      }

      if (data is! Map<String, dynamic>) {
        throw const AiException(
          'Invalid response received from the AI service.',
        );
      }

      final choices = data['choices'];

      if (choices is! List || choices.isEmpty) {
        throw const AiException(
          'The AI returned an empty response.',
        );
      }

      final firstChoice = choices.first;

      if (firstChoice is! Map) {
        throw const AiException(
          'Invalid AI response format.',
        );
      }

      final responseMessage = firstChoice['message'];

      if (responseMessage is! Map) {
        throw const AiException(
          'The AI response message is missing.',
        );
      }

      final content = responseMessage['content'];

      if (content is! String || content.trim().isEmpty) {
        throw const AiException(
          'The AI returned an empty message.',
        );
      }

      return content.trim();
    } on AiException {
      rethrow;
    } catch (error) {
      if (error.toString().contains('TimeoutException')) {
        throw const AiException(
          'The AI request timed out. Please try again.',
        );
      }

      throw const AiException(
        'Could not connect to the AI service. Check your internet connection.',
      );
    }
  }
}

class AiException implements Exception {
  const AiException(this.message);

  final String message;

  @override
  String toString() => message;
}