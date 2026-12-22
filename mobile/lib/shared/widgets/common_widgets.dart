import 'package:flutter/material.dart';

import '../design_system/afya_theme.dart';
import 'design_widgets.dart';

/// A pill with text; the colour repeats the meaning of the words and is never the only signal.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, this.tone = Tone.neutral});

  final String label;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final colors = toneColors(context, tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: colors.background, borderRadius: BorderRadius.circular(999)),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: colors.foreground, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Round avatar with the initials of a name. The API returns no photos, so none are drawn.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({super.key, required this.name, this.radius = 24});

  final String name;
  final double radius;

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    final first = String.fromCharCode(parts.first.runes.first);
    if (parts.length == 1) return first.toUpperCase();
    return (first + String.fromCharCode(parts.last.runes.first)).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: radius,
        backgroundColor: scheme.primaryContainer,
        child: Text(
          _initials,
          style: TextStyle(color: scheme.onPrimaryContainer, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

/// Section heading with an optional trailing action ("View all").
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AfyaSpacing.m, bottom: AfyaSpacing.s),
      child: Row(
        children: [
          Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
          ?trailing,
        ],
      ),
    );
  }
}

/// A label above a value, used on detail screens.
class LabeledValue extends StatelessWidget {
  const LabeledValue({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 2),
          // Server text: always plain Text, never HTML.
          Text(value, style: theme.textTheme.bodyLarge),
        ],
      ),
    );
  }
}

/// A tappable row inside a card (menu rows, list entries).
class CardTile extends StatelessWidget {
  const CardTile({super.key, required this.title, this.subtitle, this.leading, this.trailing, this.onTap});

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // A plain icon is shown the way the design shows it: white circle on a tinted card.
    final lead = leading is Icon && (leading as Icon).icon != null
        ? CircleIcon((leading as Icon).icon!, size: 44, background: Colors.white)
        : leading;
    return Padding(
      padding: const EdgeInsets.only(bottom: AfyaSpacing.s + 4),
      child: DecoratedBox(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), boxShadow: afyaCardShadow),
        child: Material(
          color: AfyaColors.field,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AfyaColors.hairline),
          ),
          child: ListTile(
            minVerticalPadding: AfyaSpacing.s + 4,
            iconColor: AfyaColors.ink,
            leading: lead,
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: subtitle == null ? null : Text(subtitle!),
            trailing: trailing ?? (onTap == null ? null : const Icon(Icons.chevron_right, color: AfyaColors.inkHint)),
            onTap: onTap,
          ),
        ),
      ),
    );
  }
}

/// Full-width primary button that shows a spinner while [busy] and cannot be pressed twice.
class BusyButton extends StatelessWidget {
  const BusyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.destructive = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    // A destructive action is quiet (pink tint, red text) so it is never the most inviting button on screen.
    return FilledButton(
      style: destructive
          ? FilledButton.styleFrom(backgroundColor: AfyaColors.dangerTint, foregroundColor: AfyaColors.danger)
          : null,
      onPressed: busy ? null : onPressed,
      child: busy
          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
          : Text(label),
    );
  }
}

/// An inline message under a form, for a failure or a hint.
class InlineMessage extends StatelessWidget {
  const InlineMessage(this.text, {super.key, this.tone = Tone.danger});

  final String text;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final colors = toneColors(context, tone);
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AfyaSpacing.m),
        decoration: BoxDecoration(color: colors.background, borderRadius: BorderRadius.circular(AfyaSpacing.radius)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // The icon repeats the meaning of the colour, so it never depends on colour alone.
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(_icon(tone), size: 20, color: colors.foreground),
            ),
            const SizedBox(width: AfyaSpacing.s + 2),
            Expanded(
              child: Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.foreground)),
            ),
          ],
        ),
      ),
    );
  }

  static IconData _icon(Tone tone) => switch (tone) {
    Tone.danger => Icons.error_outline,
    Tone.success => Icons.check_circle_outline,
    Tone.warning => Icons.warning_amber_rounded,
    Tone.info || Tone.neutral => Icons.info_outline,
  };
}
