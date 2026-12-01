import 'dart:convert';
import 'package:http/http.dart' as http;

class AIChatService {
  static const String baseUrl = 'http://10.21.3.100:3000/chat';

  static Future<String> sendMessage(String message) async {
    try {
      final response = await http.post(
        Uri.parse(baseUrl),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'message': message,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['reply'] ?? 'No response received.';
      } else {
        return 'Server error: ${response.statusCode}';
      }
    } catch (e) {
      return 'Unable to connect to Safarivo AI. Please try again.';
    }
  }
}