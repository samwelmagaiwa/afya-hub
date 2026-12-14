import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../design_system/afya_theme.dart';
import 'design_widgets.dart';

/// Banner for a screen whose feature has no backend yet.
class NotAvailableBanner extends StatelessWidget {
  const NotAvailableBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = toneColors(context, Tone.warning);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AfyaSpacing.m),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(AfyaSpacing.radius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleIcon(Icons.hourglass_empty, size: 40, background: Colors.white, color: colors.foreground),
          const SizedBox(width: AfyaSpacing.m - 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.notAvailableTitle,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(color: colors.foreground),
                ),
                const SizedBox(height: 2),
                Text(
                  l.notAvailableBody,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.foreground),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Frame for a layout-only screen. The banner stays on top; everything below it is drawn from the design but is
/// inert (no taps, no focus, hidden from screen readers) and holds no data, so nothing can be sent or invented.
class PreviewScaffold extends StatelessWidget {
  const PreviewScaffold({super.key, required this.title, required this.children, this.bottom});

  final String title;
  final List<Widget> children;

  /// A primary action drawn at the bottom (disabled).
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          const NotAvailableBanner(),
          const SizedBox(height: AfyaSpacing.m),
          ExcludeSemantics(
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.55,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: bottom == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(AfyaSpacing.screen),
                child: ExcludeSemantics(child: IgnorePointer(child: Opacity(opacity: 0.55, child: bottom))),
              ),
            ),
    );
  }
}

/// A grey block standing in for content that does not exist yet.
class Skeleton extends StatelessWidget {
  const Skeleton({super.key, this.width, this.height = 14, this.radius = 6});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AfyaColors.tintStrong,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// A card with a title line and skeleton lines, used by layout-only screens.
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key, required this.title, this.lines = 2, this.leading, this.trailing});

  final String title;
  final int lines;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AfyaSpacing.s),
      child: SoftCard(
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: AfyaSpacing.m)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: AfyaSpacing.s),
                  for (var i = 0; i < lines; i++) ...[
                    Skeleton(width: i.isEven ? 180 : 120),
                    const SizedBox(height: 6),
                  ],
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}
