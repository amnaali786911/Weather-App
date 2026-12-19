import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/weather.dart';

/// Talks to the free Open-Meteo APIs (no API key needed).
class WeatherService {
  static const _timeout = Duration(seconds: 15);

  Future<String> fetchRaw(City city, {required bool metric}) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': city.lat.toString(),
      'longitude': city.lon.toString(),
      'current':
          'temperature_2m,relative_humidity_2m,apparent_temperature,is_day,weather_code,pressure_msl,wind_speed_10m,visibility',
      'hourly': 'temperature_2m,weather_code,precipitation_probability',
      'daily':
          'weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset',
      'timezone': 'auto',
      'forecast_days': '7',
      'temperature_unit': metric ? 'celsius' : 'fahrenheit',
      'wind_speed_unit': metric ? 'kmh' : 'mph',
    });
    final res = await http.get(uri).timeout(_timeout);
    if (res.statusCode != 200) {
      throw Exception('Weather service error (${res.statusCode})');
    }
    return utf8.decode(res.bodyBytes);
  }

  Future<List<City>> searchCities(String query) async {
    final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': query,
      'count': '8',
      'language': 'en',
      'format': 'json',
    });
    final res = await http.get(uri).timeout(_timeout);
    if (res.statusCode != 200) {
      throw Exception('Search error (${res.statusCode})');
    }
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final results = (data['results'] as List?) ?? [];
    return results.map((r) {
      final place = [r['admin1'], r['country']]
          .where((e) => e != null && (e as String).isNotEmpty)
          .join(', ');
      return City(
        name: r['name'] as String,
        country: place,
        lat: (r['latitude'] as num).toDouble(),
        lon: (r['longitude'] as num).toDouble(),
      );
    }).toList();
  }
}
