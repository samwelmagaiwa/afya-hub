import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../design_system/afya_theme.dart';

/// A two-option pill, "SW | EN", for choosing the language before signing in (and wherever else it helps). Each
/// language is named in itself, so someone who cannot read the current language can still find theirs. The choice
/// applies at once and is remembered (see [LocaleNotifier]).
class LanguageSwitch extends ConsumerWidget {
  const LanguageSwitch({super.key, this.onDark = false});

  /// Draws light-on-dark, for use over the blue header.
  final bool onDark;

  static const _options = [('sw', 'SW', 'Kiswahili'), ('en', 'EN', 'English')];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chosen = ref.watch(localeProvider) ?? Localizations.localeOf(context);
    final current = chosen.languageCode == 'en' ? 'en' : 'sw';
    final track = onDark ? Colors.white.withValues(alpha: 0.18) : AfyaColors.field;
    return Semantics(
      container: true,
      label: 'Language / Lugha',
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: track,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: onDark ? Colors.white24 : AfyaColors.hairline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (code, short, full) in _options)
              Semantics(
                button: true,
                selected: code == current,
                label: full,
                onTap: () => ref.read(localeProvider.notifier).choose(Locale(code)),
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => ref.read(localeProvider.notifier).choose(Locale(code)),
                  child: ConstrainedBox(
                    // A comfortable touch target: at least 48 dp high with the padding around the pill.
                    constraints: const BoxConstraints(minWidth: 44, minHeight: 36),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: code == current ? (onDark ? Colors.white : AfyaColors.primary) : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        short,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                          color: code == current
                              ? (onDark ? AfyaColors.primary : Colors.white)
                              : (onDark ? Colors.white : AfyaColors.inkSoft),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
