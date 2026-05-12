import 'package:flutter/material.dart';

class NonprofitOrg {
  final int ein;
  final String name;
  final String city;
  final String state;
  final String nteeCode;
  final String? website;

  const NonprofitOrg({
    required this.ein,
    required this.name,
    required this.city,
    required this.state,
    required this.nteeCode,
    this.website,
  });

  String get location {
    if (city.isNotEmpty && state.isNotEmpty) return '$city, $state';
    if (state.isNotEmpty) return state;
    return 'USA';
  }

  String get categoryLabel {
    if (nteeCode.isEmpty) return 'Nonprofit';
    return switch (nteeCode[0].toUpperCase()) {
      'A' => 'Arts & Culture',
      'B' => 'Education',
      'C' => 'Environment',
      'D' => 'Animals',
      'E' || 'F' || 'G' || 'H' => 'Health',
      'I' || 'J' || 'K' || 'L' || 'M' || 'N' || 'O' || 'P' => 'Human Services',
      'Q' => 'International',
      'R' || 'S' || 'T' || 'U' || 'V' || 'W' => 'Public Benefit',
      _ => 'Nonprofit',
    };
  }

  List<Color> get categoryColors {
    if (nteeCode.isEmpty) return [const Color(0xFF06B6D4), const Color(0xFF0891B2)];
    return switch (nteeCode[0].toUpperCase()) {
      'A' => [const Color(0xFF8B5CF6), const Color(0xFF7C3AED)],
      'B' => [const Color(0xFF3B82F6), const Color(0xFF2563EB)],
      'C' => [const Color(0xFF10B981), const Color(0xFF059669)],
      'D' => [const Color(0xFFF59E0B), const Color(0xFFD97706)],
      'E' || 'F' || 'G' || 'H' => [const Color(0xFFEF4444), const Color(0xFFDC2626)],
      'I' || 'J' || 'K' || 'L' || 'M' || 'N' || 'O' || 'P' =>
        [const Color(0xFF06B6D4), const Color(0xFF0891B2)],
      'Q' => [const Color(0xFF6366F1), const Color(0xFF4F46E5)],
      'R' || 'S' || 'T' || 'U' || 'V' || 'W' => [const Color(0xFF8B5CF6), const Color(0xFF6D28D9)],
      _ => [const Color(0xFF06B6D4), const Color(0xFF0891B2)],
    };
  }

  String get formattedEin {
    final s = ein.toString().padLeft(9, '0');
    return '${s.substring(0, 2)}-${s.substring(2)}';
  }

  Uri get propublicaUri =>
      Uri.parse('https://projects.propublica.org/nonprofits/organizations/$ein');

  factory NonprofitOrg.fromJson(Map<String, dynamic> json) {
    return NonprofitOrg(
      ein: (json['ein'] as num?)?.toInt() ?? 0,
      name: _toTitleCase(json['name'] as String? ?? ''),
      city: _toTitleCase(json['city'] as String? ?? ''),
      state: (json['state'] as String? ?? '').toUpperCase(),
      nteeCode: json['ntee_code'] as String? ?? '',
      website: json['website'] as String?,
    );
  }

  static String _toTitleCase(String s) {
    if (s.isEmpty) return s;
    const small = {'of', 'the', 'and', 'in', 'for', 'a', 'an', 'or', 'at', 'to'};
    final words = s.toLowerCase().split(' ');
    return words.asMap().entries.map((e) {
      final w = e.value;
      if (w.isEmpty) return w;
      if (e.key > 0 && small.contains(w)) return w;
      return w[0].toUpperCase() + w.substring(1);
    }).join(' ');
  }
}
