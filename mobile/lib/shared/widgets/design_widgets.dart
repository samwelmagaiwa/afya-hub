import 'package:flutter/material.dart';

import '../design_system/afya_theme.dart';
import 'illustrations.dart';

/// The app mark: a heart with a pulse line (Material's monitor-heart glyph) in the primary blue.
class AfyaLogo extends StatelessWidget {
  const AfyaLogo({super.key, this.size = 40, this.color = AfyaColors.primary});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Icon(Icons.monitor_heart_outlined, size: size, color: color),
    );
  }
}

/// A glyph in a pale-blue circle (quick actions, record tiles, menu rows).
class CircleIcon extends StatelessWidget {
  const CircleIcon(
    this.icon, {
    super.key,
    this.size = 52,
    this.background = AfyaColors.iconCircle,
    this.color = AfyaColors.primary,
  });

  final IconData icon;
  final double size;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: background, shape: BoxShape.circle),
        child: Icon(icon, color: color, size: size * 0.46),
      ),
    );
  }
}

/// The very soft blue shadow under every card, as in the designs.
const afyaCardShadow = [
  BoxShadow(color: Color(0x380450D6), blurRadius: 24, spreadRadius: -2, offset: Offset(0, 8)),
  BoxShadow(color: Color(0x1A0450D6), blurRadius: 4, offset: Offset(0, 1)),
];

/// A stronger blue shadow for the gradient banners, so they lift off the page.
const afyaBannerShadow = [BoxShadow(color: Color(0x520450D6), blurRadius: 26, offset: Offset(0, 10))];

/// Gives a rounded banner its lifted shadow. The banner itself clips its gradient, so the shadow has to sit outside it.
class BannerShadow extends StatelessWidget {
  const BannerShadow({super.key, required this.radius, required this.child});

  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(radius), boxShadow: afyaBannerShadow),
    child: child,
  );
}

/// A tinted card with the design's hairline (the same fill as the Home tiles).
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AfyaSpacing.m),
    this.onTap,
    this.color = AfyaColors.field,
    this.margin = EdgeInsets.zero,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  /// Space around the card, so a list of cards needs no separators.
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: color,
        borderRadius: radius,
        border: Border.all(color: AfyaColors.hairline),
        boxShadow: afyaCardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// The blue gradient banner on Home. The design shows a photo on the right; the app has no photos, so a drawn
/// doctor on a soft pattern of circles stands in.
class HeroBanner extends StatelessWidget {
  const HeroBanner({super.key, required this.title, required this.action, required this.onTap});

  final String title;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: '$title. $action',
      child: BannerShadow(
        radius: 20,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              child: Container(
                // Grows with the text (large accessibility font sizes) instead of clipping it.
                constraints: const BoxConstraints(minHeight: 152),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [AfyaColors.primaryDeep, AfyaColors.primaryBright],
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(right: -30, top: -34, child: _disc(150, 0.10)),
                    Positioned(right: 36, bottom: -48, child: _disc(120, 0.08)),
                    const Positioned(right: 6, bottom: 0, child: Illustration(IllustrationKind.doctor, height: 128)),
                    Padding(
                      padding: const EdgeInsets.all(AfyaSpacing.m + 2),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 172,
                            child: Text(
                              title,
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                height: 1.2,
                              ),
                            ),
                          ),
                          const SizedBox(height: AfyaSpacing.s),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(action, style: theme.textTheme.bodySmall?.copyWith(color: Colors.white)),
                              const SizedBox(width: 6),
                              const Icon(Icons.arrow_forward, color: Colors.white, size: 16),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _disc(double size, double alpha) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: alpha),
    ),
  );
}

/// Pill tabs on a pale track (My appointments: Upcoming, Past, Cancelled).
class PillTabs extends StatelessWidget {
  const PillTabs({super.key, required this.labels, required this.selected, required this.onSelected});

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: AfyaColors.field, borderRadius: BorderRadius.circular(999)),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == selected,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelected(i),
                  child: Container(
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == selected ? AfyaColors.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      labels[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: i == selected ? Colors.white : AfyaColors.inkSoft,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Numbered steps joined by a line (booking: Select doctor, Choose date, Confirm).
class StepIndicator extends StatelessWidget {
  const StepIndicator({super.key, required this.labels, required this.current});

  final List<String> labels;

  /// Zero-based index of the active step.
  final int current;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget circle(int i) {
      final done = i < current;
      final active = i == current;
      return Container(
        width: 30,
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done || active ? (done ? AfyaColors.primary : Colors.white) : Colors.white,
          border: Border.all(color: done || active ? AfyaColors.primary : AfyaColors.hairline, width: 1.6),
        ),
        child: done
            ? const Icon(Icons.check, size: 16, color: Colors.white)
            : Text(
                '${i + 1}',
                style: TextStyle(fontWeight: FontWeight.w700, color: active ? AfyaColors.primary : AfyaColors.inkHint),
              ),
      );
    }

    return Semantics(
      container: true,
      label: '${current + 1} / ${labels.length}: ${labels[current]}',
      child: Column(
        children: [
          Row(
            children: [
              for (var i = 0; i < labels.length; i++) ...[
                circle(i),
                if (i < labels.length - 1)
                  Expanded(child: Container(height: 2, color: i < current ? AfyaColors.primary : AfyaColors.hairline)),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 0; i < labels.length; i++)
                Expanded(
                  child: Text(
                    labels[i],
                    textAlign: i == 0 ? TextAlign.start : (i == labels.length - 1 ? TextAlign.end : TextAlign.center),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: i == current ? AfyaColors.primary : AfyaColors.inkHint,
                      fontWeight: i == current ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A row of small labelled figures separated by hairlines (doctor profile: facility, distance, status).
class StatRow extends StatelessWidget {
  const StatRow({super.key, required this.items});

  /// (value, caption) pairs.
  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AfyaSpacing.m, horizontal: AfyaSpacing.s),
      decoration: BoxDecoration(
        color: AfyaColors.field,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AfyaColors.hairline),
        boxShadow: afyaCardShadow,
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              Expanded(
                child: Column(
                  children: [
                    Text(
                      items[i].$1,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      items[i].$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(color: AfyaColors.inkHint),
                    ),
                  ],
                ),
              ),
              if (i < items.length - 1) const VerticalDivider(width: 1, color: AfyaColors.hairline),
            ],
          ],
        ),
      ),
    );
  }
}

/// Decorative blue waves for the welcome and sign-in screens.
class BrandWaves extends StatelessWidget {
  const BrandWaves({super.key, this.height = 120});

  final double height;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(painter: _WavePainter()),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    Path wave(double top, double amp) {
      final p = Path()..moveTo(0, size.height);
      p.lineTo(0, top + amp);
      p.cubicTo(size.width * 0.25, top - amp, size.width * 0.55, top + amp * 2, size.width, top - amp * 0.5);
      p.lineTo(size.width, size.height);
      p.close();
      return p;
    }

    canvas.drawPath(wave(size.height * 0.30, 14), Paint()..color = AfyaColors.tintStrong.withValues(alpha: 0.7));
    canvas.drawPath(wave(size.height * 0.52, 12), Paint()..color = AfyaColors.iconCircle);
    canvas.drawPath(wave(size.height * 0.74, 10), Paint()..color = const Color(0xFF9DBCF7));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Bottom navigation destination with an optional unread badge.
class NavIcon extends StatelessWidget {
  const NavIcon({super.key, required this.icon, this.count = 0});

  final IconData icon;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Badge(
      isLabelVisible: count > 0,
      backgroundColor: AfyaColors.badge,
      label: Text('$count'),
      child: Icon(icon),
    );
  }
}

/// A blue gradient card that opens a detail screen: who or what it is about, a line of context and a status.
/// Server text goes in as plain strings and is drawn as plain text.
class GradientHeaderCard extends StatelessWidget {
  const GradientHeaderCard({super.key, required this.title, this.subtitle, this.leading, this.trailing});

  final String title;
  final String? subtitle;

  /// Usually a small avatar or a [CircleIcon] (about 44 px).
  final Widget? leading;

  /// Usually a status chip, shown at the end of the same row so the card stays one compact band.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BannerShadow(
      radius: 18,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: AfyaSpacing.m - 2, vertical: AfyaSpacing.m - 4),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [AfyaColors.primaryDeep, AfyaColors.primaryBright],
            ),
          ),
          child: Stack(
            // The circle bleeds past the padding; the rounded ClipRRect around the card trims it.
            clipBehavior: Clip.none,
            children: [
              Positioned(
                right: -30,
                top: -44,
                child: Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.10)),
                ),
              ),
              Row(
                children: [
                  if (leading != null) ...[leading!, const SizedBox(width: AfyaSpacing.m - 4)],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            style: theme.textTheme.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.9)),
                          ),
                      ],
                    ),
                  ),
                  if (trailing != null) ...[const SizedBox(width: AfyaSpacing.s), trailing!],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One fact on a detail screen: a small round icon, a label and the value. The value is plain text.
class DetailRow extends StatelessWidget {
  const DetailRow({super.key, required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleIcon(icon, size: 40),
          const SizedBox(width: AfyaSpacing.m - 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.textTheme.labelMedium?.copyWith(color: AfyaColors.inkHint)),
                const SizedBox(height: 2),
                Text(value, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The blue person banner used at the top of profile screens: a white initials circle, a bold name, one or two lines
/// under it, an optional trailing button and an optional row of chips below.
class PersonBanner extends StatelessWidget {
  const PersonBanner({
    super.key,
    required this.initials,
    required this.title,
    this.lines = const [],
    this.trailing,
    this.footer,
  });

  final String initials;
  final String title;
  final List<String> lines;
  final Widget? trailing;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BannerShadow(
      radius: 24,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AfyaSpacing.l - 4),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [AfyaColors.primaryDeep, AfyaColors.primaryBright],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      alignment: Alignment.center,
                      child: initials.isEmpty
                          ? const Icon(Icons.person_outline, color: AfyaColors.primary, size: 28)
                          : Text(
                              initials,
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: AfyaColors.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: AfyaSpacing.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
                        ),
                        for (final line in lines)
                          Text(
                            line,
                            style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.92)),
                          ),
                      ],
                    ),
                  ),
                  ?trailing,
                ],
              ),
              if (footer != null) ...[const SizedBox(height: AfyaSpacing.m - 2), footer!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Tiles in equal-width columns whose row height follows the tallest tile. A fixed aspect ratio overflows on narrow
/// phones (360 dp is common) and when the person has a larger text size; this grows instead. The last row is padded
/// with empty cells so every tile keeps the same width.
class TileGrid extends StatelessWidget {
  const TileGrid({super.key, required this.columns, required this.children, this.spacing = 10});

  final int columns;
  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var start = 0; start < children.length; start += columns) {
      final cells = <Widget>[];
      for (var i = 0; i < columns; i++) {
        if (i > 0) cells.add(SizedBox(width: spacing));
        final index = start + i;
        cells.add(Expanded(child: index < children.length ? children[index] : const SizedBox.shrink()));
      }
      if (rows.isNotEmpty) rows.add(SizedBox(height: spacing));
      rows.add(IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: cells)));
    }
    return Column(children: rows);
  }
}
