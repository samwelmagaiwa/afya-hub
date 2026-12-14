import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/app_localizations.dart';

/// The colours of one of the design kits (designs 18 to 26 each have their own). A layout-only screen takes the palette
/// of the image it mirrors; the screens that work with the API keep the app's own palette so the product stays one
/// product.
@immutable
class KitPalette {
  const KitPalette({
    required this.bg,
    required this.card,
    required this.ink,
    required this.inkSoft,
    required this.primary,
    required this.onPrimary,
    required this.chip,
    this.accent,
    this.dark = false,
    this.cardRadius = 20,
  });

  final Color bg;
  final Color card;
  final Color ink;
  final Color inkSoft;
  final Color primary;
  final Color onPrimary;

  /// Back button and segmented-control background.
  final Color chip;
  final Color? accent;
  final bool dark;
  final double cardRadius;

  /// A neutral placeholder bar: layout screens hold no data, so text is drawn as bars.
  Color get bar => ink.withValues(alpha: dark ? 0.18 : 0.10);
}

/// The app theme re-coloured for one kit: text, icons, and the scaffold take the kit's palette.
ThemeData kitThemeData(BuildContext context, KitPalette p) {
  final base = Theme.of(context);
  final scheme = p.dark ? const ColorScheme.dark() : base.colorScheme;
  return base.copyWith(
    brightness: p.dark ? Brightness.dark : Brightness.light,
    colorScheme: scheme.copyWith(primary: p.primary, onPrimary: p.onPrimary, surface: p.card),
    scaffoldBackgroundColor: p.bg,
    textTheme: base.textTheme.apply(bodyColor: p.ink, displayColor: p.ink),
    iconTheme: IconThemeData(color: p.ink),
  );
}

/// Frame for a layout-only screen drawn in a kit's own colours: back button, big title, one slim "not available yet"
/// notice, then the design. The design is inert (no taps, no focus, hidden from screen readers) and holds no data.
class KitScaffold extends StatelessWidget {
  const KitScaffold({
    super.key,
    required this.palette,
    required this.title,
    required this.children,
    this.bottom,
    this.leadingTitle = true,
    this.padding = const EdgeInsets.fromLTRB(20, 8, 20, 24),
  });

  final KitPalette palette;
  final String title;
  final List<Widget> children;
  final Widget? bottom;
  final bool leadingTitle;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final theme = kitThemeData(context, p);
    final text = theme.textTheme;
    return Theme(
      data: theme,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: p.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: p.bg,
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: padding,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: KitBackButton(palette: p),
                      ),
                      const SizedBox(height: 14),
                      if (title.isNotEmpty)
                        Text(title, style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 10),
                      KitNotice(palette: p),
                      const SizedBox(height: 16),
                      ExcludeSemantics(
                        child: IgnorePointer(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
                        ),
                      ),
                    ],
                  ),
                ),
                if (bottom != null)
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                    decoration: BoxDecoration(
                      color: p.dark ? p.bg : Colors.white,
                      border: Border(top: BorderSide(color: p.ink.withValues(alpha: 0.08))),
                    ),
                    child: ExcludeSemantics(child: IgnorePointer(child: bottom)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class KitBackButton extends StatelessWidget {
  const KitBackButton({super.key, required this.palette});

  final KitPalette palette;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: MaterialLocalizations.of(context).backButtonTooltip,
      child: Material(
        color: palette.chip,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.of(context).maybePop(),
          child: SizedBox(
            width: 52,
            height: 52,
            child: Icon(Icons.chevron_left, size: 30, color: palette.dark ? Colors.white : palette.ink),
          ),
        ),
      ),
    );
  }
}

/// One quiet line that says the screen is a drawing: nothing here is sent, received or invented.
class KitNotice extends StatelessWidget {
  const KitNotice({super.key, required this.palette});

  final KitPalette palette;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final fg = palette.dark ? const Color(0xFFFBBF24) : const Color(0xFF9A5B00);
    final bg = palette.dark ? const Color(0xFF2A2008) : const Color(0xFFFFF1DC);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(Icons.hourglass_empty, size: 18, color: fg),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.notAvailableTitle,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(color: fg, fontWeight: FontWeight.w800),
                ),
                Text(
                  l.notAvailableBody,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: fg, height: 1.25),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class KitCard extends StatelessWidget {
  const KitCard({
    super.key,
    required this.palette,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color,
    this.margin,
  });

  final KitPalette palette;
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final EdgeInsets? margin;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? palette.card,
        borderRadius: BorderRadius.circular(palette.cardRadius),
        boxShadow: palette.dark
            ? null
            : const [BoxShadow(color: Color(0x0F000000), blurRadius: 14, offset: Offset(0, 4))],
      ),
      child: child,
    );
  }
}

/// A grey bar standing in for text or a number.
class KitBar extends StatelessWidget {
  const KitBar(this.palette, {super.key, this.width = 90, this.height = 12, this.color});

  final KitPalette palette;
  final double width;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(color: color ?? palette.bar, borderRadius: BorderRadius.circular(height / 2)),
  );
}

/// A reference-range bar with a marker. [position] is 0 to 1 along the bar; the lighter part is the normal range.
class KitRangeBar extends StatelessWidget {
  const KitRangeBar({
    super.key,
    required this.position,
    required this.marker,
    required this.track,
    this.zone,
    this.zoneFrom = 0.25,
    this.zoneTo = 0.75,
    this.height = 8,
    this.markerSize = 16,
    this.markerRing = false,
  });

  final double position;
  final Color marker;
  final Color track;
  final Color? zone;
  final double zoneFrom;
  final double zoneTo;
  final double height;
  final double markerSize;
  final bool markerRing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        return SizedBox(
          height: markerSize,
          child: Stack(
            alignment: Alignment.centerLeft,
            clipBehavior: Clip.none,
            children: [
              Container(
                height: height,
                decoration: BoxDecoration(color: track, borderRadius: BorderRadius.circular(height)),
              ),
              if (zone != null)
                Positioned(
                  left: w * zoneFrom,
                  width: w * (zoneTo - zoneFrom),
                  child: Container(
                    height: height,
                    decoration: BoxDecoration(color: zone, borderRadius: BorderRadius.circular(height)),
                  ),
                ),
              Positioned(
                left: (w - markerSize) * position.clamp(0, 1),
                child: Container(
                  width: markerSize,
                  height: markerSize,
                  decoration: BoxDecoration(
                    color: marker,
                    shape: BoxShape.circle,
                    border: markerRing ? Border.all(color: Colors.white, width: 2) : null,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Dashed grid lines for chart backgrounds.
class DashedGridPainter extends CustomPainter {
  DashedGridPainter({required this.color, this.columns = 6, this.rows = 3});

  final Color color;
  final int columns;
  final int rows;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    void dashed(Offset a, Offset b) {
      const dash = 4.0;
      const gap = 4.0;
      final total = (b - a).distance;
      final dir = (b - a) / total;
      for (var d = 0.0; d < total; d += dash + gap) {
        canvas.drawLine(a + dir * d, a + dir * (d + dash).clamp(0, total), paint);
      }
    }

    for (var i = 0; i <= columns; i++) {
      final x = size.width * i / columns;
      dashed(Offset(x, 0), Offset(x, size.height));
    }
    for (var j = 0; j <= rows; j++) {
      final y = size.height * j / rows;
      dashed(Offset(0, y), Offset(size.width, y));
    }
  }

  @override
  bool shouldRepaint(DashedGridPainter old) => old.color != color;
}
