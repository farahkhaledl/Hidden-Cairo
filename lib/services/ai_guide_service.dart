import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Asks a cloud AI model (OpenAI chat completions) questions about a
/// landmark, with a direct REST call through the http package.
///
/// The key comes from `.env` at build time:
///   flutter run --dart-define-from-file=.env
///
/// Note: a key inside the app can be extracted by anyone who has the app.
/// That is fine for a class project. For a real release, send the request
/// to your own backend (for example a Supabase Edge Function) and keep the
/// key there.
class AiGuideService {
  static const String _apiKey = String.fromEnvironment('OPENAI_API_KEY');
  static const String _model = 'gpt-4o-mini';
  static final Uri _url = Uri.parse(
    'https://api.openai.com/v1/chat/completions',
  );

  /// False when no key was given in `.env`.
  static bool get isConfigured => _apiKey.isNotEmpty;

  /// Sends [question] about [landmarkName] and returns the answer text.
  Future<String> ask({
    required String landmarkName,
    required String question,
  }) async {
    if (!isConfigured) {
      throw Exception('Add OPENAI_API_KEY to your .env file first.');
    }

    final body = {
      'model': _model,
      'max_tokens': 300,
      'messages': [
        {
          'role': 'system',
          'content':
              'You are a friendly tour guide in Historic Cairo. '
              'Answer in 3 to 5 short sentences.',
        },
        {'role': 'user', 'content': 'About $landmarkName: $question'},
      ],
    };

    debugPrint('AiGuideService: asking about $landmarkName');
    final response = await http
        .post(
          _url,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $_apiKey',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      debugPrint('AiGuideService: error ${response.statusCode}');
      throw Exception('The AI guide is not available (${response.statusCode}).');
    }

    final data = jsonDecode(utf8.decode(response.bodyBytes));
    return (data['choices'][0]['message']['content'] as String).trim();
  }
}
