import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum QuickAccessType { monthly, income, expenses, goal }

typedef QuickAccess = ({QuickAccessType type, int? goalId});

const int maxQuickAccesses = 5;
const List<QuickAccess> defaultQuickAccesses = <QuickAccess>[
  (type: QuickAccessType.monthly, goalId: null),
];

class QuickAccessPreferences {
  QuickAccessPreferences({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  String _key(String account) => 'saveup_quick_access_v1.$account';

  Future<List<QuickAccess>> read(String account) async {
    final String? stored = await _preferences.getString(_key(account));
    if (stored == null) {
      return defaultQuickAccesses;
    }
    try {
      final Object? decoded = jsonDecode(stored);
      if (decoded is! List<Object?>) {
        return defaultQuickAccesses;
      }
      return List<QuickAccess>.unmodifiable(
        decoded
            .whereType<Map<String, Object?>>()
            .expand(_decode)
            .take(maxQuickAccesses),
      );
    } on FormatException {
      return defaultQuickAccesses;
    }
  }

  Iterable<QuickAccess> _decode(Map<String, Object?> item) sync* {
    final Object? goal = item['goalId'];
    for (final QuickAccessType type in QuickAccessType.values) {
      if (item['type'] == type.name) {
        yield (
          type: type,
          goalId: type == QuickAccessType.goal && goal is int ? goal : null,
        );
        return;
      }
    }
  }

  Future<void> write(String account, List<QuickAccess> entries) {
    return _preferences.setString(
      _key(account),
      jsonEncode(<Object?>[
        for (final QuickAccess entry in entries.take(maxQuickAccesses))
          <String, Object?>{'type': entry.type.name, 'goalId': entry.goalId},
      ]),
    );
  }
}

final quickAccessPreferencesProvider = Provider<QuickAccessPreferences>(
  (Ref ref) => QuickAccessPreferences(),
);

final quickAccessesProvider = FutureProvider.autoDispose
    .family<List<QuickAccess>, String>(
      (Ref ref, String account) =>
          ref.watch(quickAccessPreferencesProvider).read(account),
    );
