import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/weather.dart';
import 'services/weather_service.dart';

const _myLocationName = 'My location';

const _defaultCities = [
  City(name: 'Rawalpindi', country: 'Punjab, Pakistan', lat: 33.6007, lon: 73.0679),
  City(name: 'Lahore', country: 'Punjab, Pakistan', lat: 31.5497, lon: 74.3436),
  City(name: 'Karachi', country: 'Sindh, Pakistan', lat: 24.8608, lon: 67.0104),
];

class AppController extends ChangeNotifier {
  final service = WeatherService();
  SharedPreferences? _prefs;

  List<City> cities = [];
  int selected = 0;
  bool metric = true;
  ThemeMode themeMode = ThemeMode.system;

  Weather? weather;
  bool loading = false;
  bool fromCache = false;
  String? error;

  City? get city => cities.isEmpty ? null : cities[selected];

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _prefs = prefs;
    metric = prefs.getBool('metric') ?? true;
    themeMode = ThemeMode.values[(prefs.getInt('theme') ?? 0).clamp(0, 2)];

    final raw = prefs.getStringList('cities') ?? [];
    cities = raw
        .map((s) => City.fromJson(jsonDecode(s) as Map<String, dynamic>))
        .toList();

    if (cities.isEmpty) {
      // First launch: start with popular cities, then try GPS.
      cities = List.of(_defaultCities);
      selected = 0;
      await _save();
      if (await useMyLocation() == null) return;
    } else {
      selected = (prefs.getInt('selected') ?? 0).clamp(0, cities.length - 1);
    }
    await refresh();
  }

  Future<void> _save() async {
    final p = _prefs;
    if (p == null) return;
    await p.setStringList(
        'cities', cities.map((c) => jsonEncode(c.toJson())).toList());
    await p.setInt('selected', selected);
    await p.setBool('metric', metric);
    await p.setInt('theme', themeMode.index);
  }

  String _cacheKey(City c) => 'cache_${c.key}_${metric ? 'm' : 'i'}';

  Future<void> refresh() async {
    final c = city;
    if (c == null) return;
    loading = true;
    error = null;
    notifyListeners();

    try {
      final body = await service.fetchRaw(c, metric: metric);
      if (c != city) return; // user switched city meanwhile
      weather = Weather.fromJson(jsonDecode(body) as Map<String, dynamic>);
      fromCache = false;
      await _prefs?.setString(_cacheKey(c), body);
    } catch (_) {
      if (c != city) return;
      final cached = _prefs?.getString(_cacheKey(c));
      if (cached != null) {
        weather = Weather.fromJson(jsonDecode(cached) as Map<String, dynamic>);
        fromCache = true;
      } else {
        weather = null;
        error = 'Could not load the weather. Please check your internet connection.';
      }
    }
    loading = false;
    notifyListeners();
  }

  Future<void> selectCity(int i) async {
    if (i == selected) return;
    selected = i;
    weather = null;
    await _save();
    await refresh();
  }

  Future<void> addCity(City c) async {
    final existing = cities.indexWhere((x) => x.key == c.key);
    if (existing >= 0) {
      await selectCity(existing);
      return;
    }
    cities.add(c);
    selected = cities.length - 1;
    weather = null;
    await _save();
    await refresh();
  }

  Future<void> removeCity(int i) async {
    if (cities.length <= 1) return;
    cities.removeAt(i);
    if (selected >= cities.length) selected = cities.length - 1;
    weather = null;
    await _save();
    await refresh();
  }

  Future<void> setMetric(bool value) async {
    if (metric == value) return;
    metric = value;
    weather = null;
    await _save();
    await refresh();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    await _save();
    notifyListeners();
  }

  /// Returns null on success, or a message to show the user.
  Future<String?> useMyLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return 'Location services are turned off.';
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return 'Location permission was denied.';
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 15),
        ),
      );
      cities.removeWhere((c) => c.name == _myLocationName);
      cities.insert(
        0,
        City(
            name: _myLocationName,
            country: '',
            lat: pos.latitude,
            lon: pos.longitude),
      );
      selected = 0;
      weather = null;
      await _save();
      await refresh();
      return null;
    } catch (_) {
      return 'Could not get your location.';
    }
  }
}
