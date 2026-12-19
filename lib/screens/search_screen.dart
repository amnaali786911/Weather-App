import 'dart:async';

import 'package:flutter/material.dart';

import '../controller.dart';
import '../models/weather.dart';

class SearchScreen extends StatefulWidget {
  final AppController controller;
  const SearchScreen({super.key, required this.controller});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _text = TextEditingController();
  Timer? _debounce;
  List<City> _results = [];
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    final q = value.trim();
    if (q.length < 2) {
      setState(() {
        _results = [];
        _message = null;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () => _search(q));
  }

  Future<void> _search(String q) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final r = await widget.controller.service.searchCities(q);
      if (!mounted) return;
      setState(() {
        _results = r;
        _message = r.isEmpty ? 'No cities found.' : null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _message = 'Search failed. Check your connection.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _text,
          autofocus: true,
          onChanged: _onChanged,
          decoration: const InputDecoration(
            hintText: 'Search city (e.g. Murree)',
            border: InputBorder.none,
          ),
        ),
      ),
      body: Column(
        children: [
          if (_busy) const LinearProgressIndicator(),
          if (_message != null)
            Padding(padding: const EdgeInsets.all(24), child: Text(_message!)),
          Expanded(
            child: ListView.builder(
              itemCount: _results.length,
              itemBuilder: (_, i) {
                final c = _results[i];
                return ListTile(
                  leading: const Icon(Icons.location_city),
                  title: Text(c.name),
                  subtitle: Text(c.country),
                  onTap: () async {
                    await widget.controller.addCity(c);
                    if (context.mounted) Navigator.pop(context);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
