import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';

/// The signed-in patient's own name, for greeting and header cards. It is read once from the identity endpoint and kept
/// in memory only: never written to disk, never logged. The server records each read of identity, so this is read once
/// per signed-in session, not on every screen. If it cannot be read, screens fall back to a plain welcome.
final patientNameProvider = FutureProvider<String?>((ref) async {
  final repository = ref.watch(accountRepositoryProvider);
  try {
    final name = (await repository.identity()).legalName.trim();
    return name.isEmpty ? null : name;
  } catch (_) {
    return null;
  }
});

/// Up to two initials of [name] (first and last word), upper-cased.
String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '';
  final first = String.fromCharCode(parts.first.runes.first);
  final last = parts.length > 1 ? String.fromCharCode(parts.last.runes.first) : '';
  return (first + last).toUpperCase();
}
