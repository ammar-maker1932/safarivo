
import 'dart:convert';
import 'package:http/http.dart' as http;

class PythonAIService {
  static const String baseUrl = 'http://192.168.10.5:5000';

  static Future<String> sendMessage(String message) async {
    final response = await http.post(
      Uri.parse('$baseUrl/chat'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'message': message,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['message'] ?? 'No response received.';
    }

    throw Exception('Python backend connection failed');
  }
}
