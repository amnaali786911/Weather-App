import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../controller.dart';
import '../models/weather.dart';
import 'search_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  final AppController controller;
  const HomeScreen({super.key, required this.controller});

  Future<void> _useLocation(BuildContext context) async {
    final msg = await controller.useMyLocation();
    if (msg != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final c = controller;
        return Scaffold(
          appBar: AppBar(
            title: Text(c.city?.label ?? 'Weather'),
            actions: [
              IconButton(
                tooltip: 'Use my location',
                icon: const Icon(Icons.my_location),
                onPressed: () => _useLocation(context),
              ),
              IconButton(
                tooltip: 'Add city',
                icon: const Icon(Icons.add_location_alt_outlined),
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => SearchScreen(controller: c))),
              ),
              IconButton(
                tooltip: 'Settings',
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => SettingsScreen(controller: c))),
              ),
            ],
          ),
          body: Column(
            children: [
              _CityChips(controller: c),
              Expanded(child: _Body(controller: c)),
            ],
          ),
        );
      },
    );
  }
}

class _CityChips extends StatelessWidget {
  final AppController controller;
  const _CityChips({required this.controller});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemCount: c.cities.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) => InputChip(
          label: Text(c.cities[i].name),
          selected: i == c.selected,
          onPressed: () => c.selectCity(i),
          onDeleted: c.cities.length > 1 ? () => c.removeCity(i) : null,
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  final AppController controller;
  const _Body({required this.controller});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final w = c.weather;

    if (w == null) {
      if (c.loading) return const Center(child: CircularProgressIndicator());
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 56),
              const SizedBox(height: 12),
              Text(c.error ?? 'No data yet.', textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: c.refresh, child: const Text('Try again')),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: c.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          _CurrentCard(weather: w, offline: c.fromCache),
          const SizedBox(height: 20),
          const _SectionTitle('Next 24 hours'),
          _HourlyList(weather: w),
          const SizedBox(height: 20),
          const _SectionTitle('7-day forecast'),
          _DailyList(weather: w),
          const SizedBox(height: 20),
          const _SectionTitle('Details'),
          _DetailsGrid(weather: w, metric: c.metric),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8, left: 4),
        child: Text(text, style: Theme.of(context).textTheme.titleMedium),
      );
}

class _CurrentCard extends StatelessWidget {
  final Weather weather;
  final bool offline;
  const _CurrentCard({required this.weather, required this.offline});

  @override
  Widget build(BuildContext context) {
    final w = weather;
    final info = describeCode(w.code, isDay: w.isDay);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: weatherGradient(w.code, w.isDay),
        ),
      ),
      child: Column(
        children: [
          Icon(info.icon, size: 72, color: Colors.white),
          Text('${w.temp.round()}°',
              style: const TextStyle(
                  fontSize: 84, fontWeight: FontWeight.w200, color: Colors.white)),
          Text(info.label,
              style: const TextStyle(fontSize: 20, color: Colors.white)),
          const SizedBox(height: 8),
          Text(
            'Feels like ${w.feelsLike.round()}°   •   H ${w.today.max.round()}°  L ${w.today.min.round()}°',
            style: const TextStyle(color: Colors.white70),
          ),
          if (offline) ...[
            const SizedBox(height: 8),
            const Text('Offline: showing last saved data',
                style: TextStyle(color: Colors.white70, fontSize: 12)),
          ],
        ],
      ),
    );
  }
}

class _HourlyList extends StatelessWidget {
  final Weather weather;
  const _HourlyList({required this.weather});

  @override
  Widget build(BuildContext context) {
    final hours = weather.hourly;
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 124,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: hours.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final h = hours[i];
          final isDay = h.time.hour >= 6 && h.time.hour < 18;
          return Container(
            width: 68,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(i == 0 ? 'Now' : DateFormat('h a').format(h.time),
                    style: Theme.of(context).textTheme.bodySmall),
                Icon(describeCode(h.code, isDay: isDay).icon, size: 26),
                Text('${h.temp.round()}°',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(h.rainChance > 0 ? '${h.rainChance}%' : ' ',
                    style: TextStyle(fontSize: 11, color: scheme.primary)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DailyList extends StatelessWidget {
  final Weather weather;
  const _DailyList({required this.weather});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: scheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          for (var i = 0; i < weather.daily.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 64,
                    child: Text(
                      i == 0 ? 'Today' : DateFormat('EEE').format(weather.daily[i].date),
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ),
                  Icon(describeCode(weather.daily[i].code).icon, size: 24),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 44,
                    child: Text(
                      weather.daily[i].rainChance > 0
                          ? '${weather.daily[i].rainChance}%'
                          : '',
                      style: TextStyle(fontSize: 12, color: scheme.primary),
                    ),
                  ),
                  const Spacer(),
                  Text('${weather.daily[i].min.round()}°',
                      style: TextStyle(color: scheme.outline)),
                  const SizedBox(width: 12),
                  Text('${weather.daily[i].max.round()}°',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DetailsGrid extends StatelessWidget {
  final Weather weather;
  final bool metric;
  const _DetailsGrid({required this.weather, required this.metric});

  @override
  Widget build(BuildContext context) {
    final w = weather;
    final tf = DateFormat('h:mm a');
    final vis = metric
        ? '${(w.visibilityMeters / 1000).toStringAsFixed(1)} km'
        : '${(w.visibilityMeters / 1609.34).toStringAsFixed(1)} mi';
    final items = <(IconData, String, String)>[
      (Icons.water_drop_outlined, 'Humidity', '${w.humidity}%'),
      (Icons.air, 'Wind', '${w.wind.round()} ${metric ? 'km/h' : 'mph'}'),
      (Icons.speed, 'Pressure', '${w.pressure.round()} hPa'),
      (Icons.visibility_outlined, 'Visibility', vis),
      (Icons.wb_twilight, 'Sunrise', tf.format(w.today.sunrise)),
      (Icons.nights_stay_outlined, 'Sunset', tf.format(w.today.sunset)),
    ];
    final scheme = Theme.of(context).colorScheme;
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 2.4,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      children: [
        for (final it in items)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(it.$1, color: scheme.primary),
                const SizedBox(width: 10),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(it.$2, style: Theme.of(context).textTheme.bodySmall),
                    Text(it.$3,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600)),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}
