import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../design_system/afya_theme.dart';
import 'design_widgets.dart';
import 'failure_message.dart';

/// Centred spinner for a screen that is loading.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Semantics(
        label: AppLocalizations.of(context).loading,
        child: Container(
          width: 64,
          height: 64,
          padding: const EdgeInsets.all(18),
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: Color(0x1A0450D6), blurRadius: 16, offset: Offset(0, 4))],
          ),
          child: const CircularProgressIndicator(strokeWidth: 3),
        ),
      ),
    );
  }
}

/// A calm error with a retry button when trying again can help.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, this.onRetry, this.message});

  final Object error;
  final VoidCallback? onRetry;

  /// Overrides the generic sentence.
  final String? message;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final canRetry = onRetry != null;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AfyaSpacing.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleIcon(
              Icons.cloud_off_outlined,
              size: 84,
              background: AfyaColors.dangerTint,
              color: AfyaColors.danger,
            ),
            const SizedBox(height: AfyaSpacing.m),
            Text(
              message ?? failureMessage(l, error),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AfyaColors.ink),
            ),
            if (canRetry) ...[
              const SizedBox(height: AfyaSpacing.m),
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(160, 48)),
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 20),
                label: Text(l.retry),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// An empty list or result, with an optional action.
class EmptyView extends StatelessWidget {
  const EmptyView({super.key, required this.icon, required this.title, this.message, this.action});

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AfyaSpacing.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // A soft halo behind the glyph so an empty screen feels intentional, not broken.
            Container(
              width: 120,
              height: 120,
              decoration: const BoxDecoration(color: AfyaColors.tint, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: CircleIcon(icon, size: 72, background: Colors.white),
            ),
            const SizedBox(height: AfyaSpacing.m),
            Text(title, style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
            if (message != null) ...[
              const SizedBox(height: AfyaSpacing.s),
              Text(
                message!,
                style: theme.textTheme.bodyMedium?.copyWith(color: AfyaColors.inkSoft),
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[const SizedBox(height: AfyaSpacing.m), action!],
          ],
        ),
      ),
    );
  }
}

/// Renders an [AsyncValue]: spinner while loading, [ErrorView] with retry on failure, [data] otherwise.
/// Server text never reaches the screen through here.
class AsyncBody<T> extends StatelessWidget {
  const AsyncBody({super.key, required this.value, required this.data, required this.onRetry});

  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return value.when(
      skipLoadingOnRefresh: true,
      loading: () => const LoadingView(),
      error: (e, _) => ErrorView(error: e, onRetry: onRetry),
      data: data,
    );
  }
}
