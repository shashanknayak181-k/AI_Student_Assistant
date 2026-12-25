import 'dart:async';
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

  List<Map<String, String>> _buildMessages(
    String message,
    List<Map<String, String>>? context,
  ) {
    return <Map<String, String>>[
      {
        'role': 'system',
        'content':
            'You are AI Student Assistant, a helpful, intelligent '
            'and friendly academic assistant. Explain concepts '
            'clearly, help students solve problems step by step, '
            'and provide accurate educational guidance.',
      },
      ...?context,
      {
        'role': 'user',
        'content': message,
      },
    ];
  }

  Future<String> sendMessage(
    String message, {
    List<Map<String, String>>? context,
  }) async {
    final buffer = StringBuffer();

    await for (final piece in streamMessage(
      message,
      context: context,
    )) {
      buffer.write(piece);
    }

    return buffer.toString().trim();
  }

  Stream<String> streamMessage(
    String message, {
    List<Map<String, String>>? context,
  }) async* {
    if (_apiKey.isEmpty ||
        _apiKey == 'PASTE_YOUR_API_KEY_HERE') {
      throw const AiException(
        'OpenRouter API key is not configured.',
      );
    }

    try {
      final request = http.Request(
        'POST',
        Uri.parse(_url),
      )
        ..headers.addAll({
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json',
          'Accept': 'text/event-stream',
        })
        ..body = jsonEncode({
          'model': _model,
          'messages': _buildMessages(message, context),
          'temperature': 0.7,
          'max_tokens': 1500,
          'stream': true,
        });

      final response = await _client.send(request).timeout(
        const Duration(seconds: 45),
      );

      if (response.statusCode != 200) {
        final errorBody = await response.stream
            .transform(utf8.decoder)
            .join()
            .timeout(const Duration(seconds: 15));

        String? errorMessage;

        try {
          final decoded = jsonDecode(errorBody);
          final error = decoded is Map ? decoded['error'] : null;

          errorMessage = error is Map
              ? error['message']?.toString()
              : null;
        } catch (_) {
          // Use the generic status message.
        }

        throw AiException(
          errorMessage ??
              'AI request failed (${response.statusCode}).',
        );
      }

      await for (final line in response.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .timeout(const Duration(seconds: 60))) {
        if (!line.startsWith('data:')) continue;

        final data = line.substring(5).trim();

        if (data.isEmpty) continue;

        if (data == '[DONE]') break;

        final decoded = jsonDecode(data);

        if (decoded is! Map<String, dynamic>) continue;

        final choices = decoded['choices'];

        if (choices is! List || choices.isEmpty) continue;

        final choice = choices.first;

        if (choice is! Map) continue;

        final delta = choice['delta'];

        if (delta is! Map) continue;

        final content = delta['content'];

        if (content is String && content.isNotEmpty) {
          yield content;
        } else if (content is List) {
          for (final part in content) {
            if (part is Map && part['text'] is String) {
              final text = part['text'] as String;

              if (text.isNotEmpty) {
                yield text;
              }
            }
          }
        }
      }
    } on AiException {
      rethrow;
    } on TimeoutException {
      throw const AiException(
        'The AI request timed out. Please try again.',
      );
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
