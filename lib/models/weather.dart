import 'package:flutter/material.dart';

class City {
  final String name;
  final String country;
  final double lat;
  final double lon;

  const City({
    required this.name,
    required this.country,
    required this.lat,
    required this.lon,
  });

  String get key => '${lat.toStringAsFixed(2)},${lon.toStringAsFixed(2)}';
  String get label => country.isEmpty ? name : '$name, $country';

  Map<String, dynamic> toJson() =>
      {'name': name, 'country': country, 'lat': lat, 'lon': lon};

  factory City.fromJson(Map<String, dynamic> j) => City(
        name: j['name'] as String,
        country: (j['country'] as String?) ?? '',
        lat: (j['lat'] as num).toDouble(),
        lon: (j['lon'] as num).toDouble(),
      );
}

class HourlyForecast {
  final DateTime time;
  final double temp;
  final int code;
  final int rainChance;
  const HourlyForecast({
    required this.time,
    required this.temp,
    required this.code,
    required this.rainChance,
  });
}

class DailyForecast {
  final DateTime date;
  final int code;
  final double max;
  final double min;
  final int rainChance;
  final DateTime sunrise;
  final DateTime sunset;
  const DailyForecast({
    required this.date,
    required this.code,
    required this.max,
    required this.min,
    required this.rainChance,
    required this.sunrise,
    required this.sunset,
  });
}

class Weather {
  final double temp;
  final double feelsLike;
  final double wind;
  final double pressure;
  final double visibilityMeters;
  final int humidity;
  final int code;
  final bool isDay;
  final List<HourlyForecast> hourly;
  final List<DailyForecast> daily;

  const Weather({
    required this.temp,
    required this.feelsLike,
    required this.wind,
    required this.pressure,
    required this.visibilityMeters,
    required this.humidity,
    required this.code,
    required this.isDay,
    required this.hourly,
    required this.daily,
  });

  DailyForecast get today => daily.first;

  factory Weather.fromJson(Map<String, dynamic> j) {
    final cur = j['current'] as Map<String, dynamic>;
    final h = j['hourly'] as Map<String, dynamic>;
    final d = j['daily'] as Map<String, dynamic>;

    final curTime = DateTime.parse(cur['time'] as String);
    final hTimes = (h['time'] as List).cast<String>();
    var start = hTimes.indexWhere((t) => !DateTime.parse(t)
        .isBefore(curTime.subtract(const Duration(minutes: 59))));
    if (start < 0) start = 0;

    final hourly = <HourlyForecast>[];
    for (var i = start; i < hTimes.length && hourly.length < 24; i++) {
      hourly.add(HourlyForecast(
        time: DateTime.parse(hTimes[i]),
        temp: (h['temperature_2m'][i] as num).toDouble(),
        code: (h['weather_code'][i] as num).toInt(),
        rainChance: (h['precipitation_probability'][i] as num?)?.toInt() ?? 0,
      ));
    }

    final dTimes = (d['time'] as List).cast<String>();
    final daily = <DailyForecast>[];
    for (var i = 0; i < dTimes.length; i++) {
      daily.add(DailyForecast(
        date: DateTime.parse(dTimes[i]),
        code: (d['weather_code'][i] as num).toInt(),
        max: (d['temperature_2m_max'][i] as num).toDouble(),
        min: (d['temperature_2m_min'][i] as num).toDouble(),
        rainChance:
            (d['precipitation_probability_max'][i] as num?)?.toInt() ?? 0,
        sunrise: DateTime.parse(d['sunrise'][i] as String),
        sunset: DateTime.parse(d['sunset'][i] as String),
      ));
    }

    return Weather(
      temp: (cur['temperature_2m'] as num).toDouble(),
      feelsLike: (cur['apparent_temperature'] as num).toDouble(),
      wind: (cur['wind_speed_10m'] as num).toDouble(),
      pressure: (cur['pressure_msl'] as num).toDouble(),
      visibilityMeters: (cur['visibility'] as num?)?.toDouble() ?? 0,
      humidity: (cur['relative_humidity_2m'] as num).toInt(),
      code: (cur['weather_code'] as num).toInt(),
      isDay: (cur['is_day'] as num).toInt() == 1,
      hourly: hourly,
      daily: daily,
    );
  }
}

class CodeInfo {
  final String label;
  final IconData icon;
  const CodeInfo(this.label, this.icon);
}

/// Maps Open-Meteo WMO weather codes to a label and an icon.
CodeInfo describeCode(int code, {bool isDay = true}) {
  switch (code) {
    case 0:
      return CodeInfo('Clear sky', isDay ? Icons.wb_sunny : Icons.nightlight_round);
    case 1:
      return CodeInfo('Mainly clear', isDay ? Icons.wb_sunny : Icons.nightlight_round);
    case 2:
      return const CodeInfo('Partly cloudy', Icons.wb_cloudy);
    case 3:
      return const CodeInfo('Overcast', Icons.cloud);
    case 45:
    case 48:
      return const CodeInfo('Fog', Icons.foggy);
    case 51:
    case 53:
    case 55:
      return const CodeInfo('Drizzle', Icons.grain);
    case 56:
    case 57:
      return const CodeInfo('Freezing drizzle', Icons.grain);
    case 61:
    case 63:
    case 65:
      return const CodeInfo('Rain', Icons.water_drop);
    case 66:
    case 67:
      return const CodeInfo('Freezing rain', Icons.water_drop);
    case 71:
    case 73:
    case 75:
    case 77:
      return const CodeInfo('Snow', Icons.ac_unit);
    case 80:
    case 81:
    case 82:
      return const CodeInfo('Rain showers', Icons.water_drop);
    case 85:
    case 86:
      return const CodeInfo('Snow showers', Icons.ac_unit);
    case 95:
      return const CodeInfo('Thunderstorm', Icons.thunderstorm);
    case 96:
    case 99:
      return const CodeInfo('Thunderstorm with hail', Icons.thunderstorm);
    default:
      return const CodeInfo('Unknown', Icons.cloud_queue);
  }
}

List<Color> weatherGradient(int code, bool isDay) {
  if (!isDay) return const [Color(0xFF0F2027), Color(0xFF2C5364)];
  if (code <= 1) return const [Color(0xFF2193B0), Color(0xFF6DD5ED)];
  if (code <= 3) return const [Color(0xFF5B86E5), Color(0xFF8FA6C9)];
  if (code == 45 || code == 48) return const [Color(0xFF757F9A), Color(0xFFA9B4C8)];
  if (code >= 95) return const [Color(0xFF232526), Color(0xFF414345)];
  if (code >= 71 && code <= 77 || code == 85 || code == 86) {
    return const [Color(0xFF83A4D4), Color(0xFF7FB6D6)];
  }
  return const [Color(0xFF4B6CB7), Color(0xFF182848)];
}
