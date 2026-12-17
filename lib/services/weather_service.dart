import 'dart:convert';

import 'package:http/http.dart' as http;

class CurrentWeather {
  const CurrentWeather({
    required this.temperatureCelsius,
    required this.humidityPercent,
    required this.windKph,
    required this.description,
    required this.weatherCode,
  });

  final num temperatureCelsius;
  final num humidityPercent;
  final num windKph;
  final String description;
  final int weatherCode;
}

class WeatherService {
  static const Map<String, (double, double)> _coordinates = {
    'Hunza': (36.3167, 74.65),
    'Skardu': (35.2971, 75.6333),
    'Naran': (34.9099, 73.6512),
    'Swat': (34.7717, 72.3602),
    'Murree': (33.9073, 73.3943),
  };

  static Future<CurrentWeather> fetchCurrent(String destination) async {
    final coordinates = _coordinates[destination];
    if (coordinates == null) {
      throw ArgumentError.value(destination);
    }

    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': coordinates.$1.toString(),
      'longitude': coordinates.$2.toString(),
      'current':
          'temperature_2m,relative_humidity_2m,weather_code,wind_speed_10m',
      'timezone': 'Asia/Karachi',
    });
    final response = await http.get(uri).timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw Exception('Weather service returned ${response.statusCode}.');
    }

    final decoded = jsonDecode(response.body);
    final current = decoded is Map ? decoded['current'] : null;
    if (current is! Map) {
      throw const FormatException('Missing current weather.');
    }
    final code = (current['weather_code'] as num?)?.toInt() ?? -1;

    return CurrentWeather(
      temperatureCelsius: current['temperature_2m'] as num,
      humidityPercent: current['relative_humidity_2m'] as num,
      windKph: current['wind_speed_10m'] as num,
      description: _description(code),
      weatherCode: code,
    );
  }

  static String _description(int code) {
    if (code == 0) return 'Clear sky';
    if (code == 1) return 'Mostly clear';
    if (code == 2) return 'Partly cloudy';
    if (code == 3) return 'Overcast';
    if (code == 45 || code == 48) return 'Foggy';
    if (code >= 51 && code <= 57) return 'Drizzle';
    if (code >= 61 && code <= 67) return 'Rain';
    if (code >= 71 && code <= 77) return 'Snow';
    if (code >= 80 && code <= 82) return 'Rain showers';
    if (code >= 85 && code <= 86) return 'Snow showers';
    if (code == 95 || code == 96 || code == 99) return 'Thunderstorms';
    return 'Weather unavailable';
  }
}
