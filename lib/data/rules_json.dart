import 'dart:convert';

import 'models.dart';

/// The rules JSON shared with the native engines (docs/03-architecture.md,
/// "Rules JSON"). Also how rules are saved on the phone.
Map<String, Object?> rulesToJson(Rules r, {required bool pro}) {
  String hhmm(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
      '${(minutes % 60).toString().padLeft(2, '0')}';
  return {
    'loudApps': r.loudApps,
    'limits': r.limits,
    'quietHours': [
      for (final q in r.quietHours)
        {
          'id': q.id,
          'name': q.name,
          'start': hhmm(q.start),
          'end': hhmm(q.end),
          'days': (q.days.toList()..sort()),
          'enabled': q.enabled,
          'apps': 'all',
        },
    ],
    'strict': r.strict,
    'maxUnlocksPerDay': r.maxUnlocksPerDay,
    'pro': pro,
  };
}

/// Parses [rulesToJson] output. Returns null for missing or broken JSON.
Rules? rulesFromJson(String? json) {
  if (json == null || json.isEmpty) return null;
  try {
    final m = jsonDecode(json) as Map<String, Object?>;
    int minutes(Object? hhmm) {
      final parts = (hhmm! as String).split(':');
      return int.parse(parts[0]) * 60 + int.parse(parts[1]);
    }

    return Rules(
      loudApps: [for (final p in (m['loudApps'] as List?) ?? const []) '$p'],
      limits: {
        for (final e in ((m['limits'] as Map?) ?? const {}).entries)
          '${e.key}': (e.value as num).toInt(),
      },
      quietHours: [
        for (final q in (m['quietHours'] as List?) ?? const [])
          if (q is Map)
            QuietHoursRule(
              id: '${q['id']}',
              name: '${q['name'] ?? ''}',
              start: minutes(q['start']),
              end: minutes(q['end']),
              days: {
                for (final d in (q['days'] as List?) ?? const []) d as int,
              },
              enabled: q['enabled'] != false,
            ),
      ],
      strict: m['strict'] == true,
      maxUnlocksPerDay: (m['maxUnlocksPerDay'] as num?)?.toInt() ?? 3,
    );
  } on Object {
    return null;
  }
}
