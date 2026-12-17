import 'dart:async';
import 'dart:convert';
import 'dart:io';

class PythonAIService {
  // Default for the Safarivo-AI Flask server on this Mac's current Wi-Fi.
  // Override with SAFARIVO_AI_URL if the Mac's LAN IP changes.
  static const String baseUrl = String.fromEnvironment(
    'SAFARIVO_AI_URL',
    defaultValue: 'http://10.19.14.68:5001',
  );
  static String get _apiRoot => baseUrl.replaceFirst(RegExp(r'/$'), '');

  static final String sessionId =
      'safarivo_${DateTime.now().millisecondsSinceEpoch}';

  static Future<Map<String, dynamic>> sendMessage(String message) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);

    try {
      final request = await client
          .postUrl(Uri.parse('$_apiRoot/chat'))
          .timeout(const Duration(seconds: 20));

      request.headers.contentType = ContentType.json;

      request.write(jsonEncode({'message': message, 'session_id': sessionId}));

      final response = await request.close().timeout(
        const Duration(seconds: 20),
      );

      final responseBody = await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 20));

      if (response.statusCode != 200) {
        return _unavailableReply(
          'The Safarivo trip planner returned an error (${response.statusCode}). Please try again.',
        );
      }

      final decoded = jsonDecode(responseBody);
      if (decoded is! Map<String, dynamic>) {
        return _unavailableReply(
          'I received an unexpected reply. Please try again.',
        );
      }
      return decoded;
    } on TimeoutException {
      return _unavailableReply(
        'Safarivo AI at $_apiRoot did not reply in time. Check the server and Wi-Fi connection, then try again.',
      );
    } on SocketException {
      return _unavailableReply(
        'I can’t reach Safarivo AI at $_apiRoot. Check that this phone and your computer are on the same Wi-Fi network.',
      );
    } catch (_) {
      return _unavailableReply(
        'Safarivo AI returned an unreadable response. Check the server and try again.',
      );
    } finally {
      client.close();
    }
  }

  static Map<String, dynamic> _unavailableReply(String message) {
    return {
      'message': message,
      'recommendations': <dynamic>[],
      'options': [
        {'label': 'Try again', 'value': 'Hello'},
      ],
    };
  }

  static Future<void> resetConversation() async {
    if (baseUrl.isEmpty) return;
    final client = HttpClient();

    try {
      final request = await client.postUrl(Uri.parse('$_apiRoot/reset'));

      request.headers.contentType = ContentType.json;

      request.write(jsonEncode({'session_id': sessionId}));

      final response = await request.close().timeout(
        const Duration(seconds: 20),
      );

      await response.drain().timeout(const Duration(seconds: 20));

      if (response.statusCode != 200) {
        throw Exception('Could not reset conversation');
      }
    } catch (_) {
      // The next chat request will show a clear connection message if offline.
    } finally {
      client.close();
    }
  }
}
