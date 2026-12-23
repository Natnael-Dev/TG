import 'package:flutter/material.dart';

import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';

/// [min] and [max] are approximate national-number lengths for demo validation.
typedef Country = ({String flag, String name, String code, int min, int max});

const countries = <Country>[
  (flag: '🇦🇺', name: 'Australia', code: '61', min: 9, max: 9),
  (flag: '🇧🇷', name: 'Brazil', code: '55', min: 10, max: 11),
  (flag: '🇨🇦', name: 'Canada', code: '1', min: 10, max: 10),
  (flag: '🇨🇳', name: 'China', code: '86', min: 11, max: 11),
  (flag: '🇪🇬', name: 'Egypt', code: '20', min: 10, max: 10),
  (flag: '🇪🇹', name: 'Ethiopia', code: '251', min: 9, max: 9),
  (flag: '🇫🇷', name: 'France', code: '33', min: 9, max: 9),
  (flag: '🇩🇪', name: 'Germany', code: '49', min: 10, max: 11),
  (flag: '🇮🇳', name: 'India', code: '91', min: 10, max: 10),
  (flag: '🇮🇩', name: 'Indonesia', code: '62', min: 9, max: 12),
  (flag: '🇮🇹', name: 'Italy', code: '39', min: 9, max: 10),
  (flag: '🇯🇵', name: 'Japan', code: '81', min: 10, max: 10),
  (flag: '🇰🇪', name: 'Kenya', code: '254', min: 9, max: 9),
  (flag: '🇲🇽', name: 'Mexico', code: '52', min: 10, max: 10),
  (flag: '🇳🇱', name: 'Netherlands', code: '31', min: 9, max: 9),
  (flag: '🇳🇬', name: 'Nigeria', code: '234', min: 10, max: 10),
  (flag: '🇵🇱', name: 'Poland', code: '48', min: 9, max: 9),
  (flag: '🇸🇦', name: 'Saudi Arabia', code: '966', min: 9, max: 9),
  (flag: '🇿🇦', name: 'South Africa', code: '27', min: 9, max: 9),
  (flag: '🇪🇸', name: 'Spain', code: '34', min: 9, max: 9),
  (flag: '🇹🇷', name: 'Turkey', code: '90', min: 10, max: 10),
  (flag: '🇺🇦', name: 'Ukraine', code: '380', min: 9, max: 9),
  (flag: '🇦🇪', name: 'United Arab Emirates', code: '971', min: 9, max: 9),
  (flag: '🇬🇧', name: 'United Kingdom', code: '44', min: 10, max: 10),
  (flag: '🇺🇸', name: 'United States', code: '1', min: 10, max: 10),
];

class CountryPickerScreen extends StatefulWidget {
  const CountryPickerScreen({super.key});
  @override
  State<CountryPickerScreen> createState() => _CountryPickerScreenState();
}

class _CountryPickerScreenState extends State<CountryPickerScreen> {
  String _query = '';
  bool _searching = false;

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase().replaceFirst('+', '');
    final list = countries.where((c) => c.name.toLowerCase().contains(q) || c.code.startsWith(q)).toList();
    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                autofocus: true,
                decoration: const InputDecoration(hintText: 'Search', border: InputBorder.none),
                onChanged: (v) => setState(() => _query = v),
              )
            : const Text('Choose a country'),
        actions: [
          IconButton(
            tooltip: _searching ? 'Close search' : 'Search countries',
            icon: Icon(_searching ? Icons.close : Icons.search),
            onPressed: () => setState(() {
              _searching = !_searching;
              _query = '';
            }),
          ),
        ],
      ),
      body: list.isEmpty
          ? const EmptyState(icon: Icons.search_off, title: 'No results')
          : ListView.builder(
              itemCount: list.length,
              itemBuilder: (context, i) {
                final c = list[i];
                final letter = i == 0 || list[i - 1].name[0] != c.name[0] ? c.name[0] : '';
                return InkWell(
                  onTap: () => Navigator.pop(context, c),
                  child: SizedBox(
                    height: 50,
                    child: Row(children: [
                      SizedBox(
                        width: 52,
                        child: Center(
                          child: Text(letter,
                              style: TextStyle(color: context.tg.secondaryText, fontSize: 18, fontWeight: FontWeight.w500)),
                        ),
                      ),
                      Text(c.flag, style: const TextStyle(fontSize: 22)),
                      const SizedBox(width: 14),
                      Expanded(child: Text(c.name, style: const TextStyle(fontSize: 16))),
                      Text('+${c.code}', style: TextStyle(fontSize: 16, color: context.tg.accent)),
                      const SizedBox(width: 20),
                    ]),
                  ),
                );
              },
            ),
    );
  }
}
