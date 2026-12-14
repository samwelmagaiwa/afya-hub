import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/kit_widgets.dart';

// Layout-only screens drawn in the palette of the design they mirror: lab results, a result trend and the medication
// record (design 18), and the health status report (design 24). They show no clinical values: numbers are dashes and
// names are bars, because the API has no lab, medication or analytics data. Nothing here sends or stores anything.

const _grey = KitPalette(
  bg: Color(0xFFF4F4F4),
  card: Colors.white,
  ink: Color(0xFF2B2F2B),
  inkSoft: Color(0xFF6B706B),
  primary: Color(0xFF8B5CF6),
  onPrimary: Colors.white,
  chip: Color(0xFFE5E5E5),
  cardRadius: 28,
);
const _purple = Color(0xFF8B5CF6);
const _lime = Color(0xFF84CC16);
const _blue = Color(0xFF3B82F6);
const _rose = Color(0xFFF43F5E);
const _yellow = Color(0xFFFACC15);

/// Lab results (design 18, left): "Past 12 months" and one card per test with its value and a range bar.
class LabResultsKitPreview extends StatelessWidget {
  const LabResultsKitPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = kitThemeData(context, _grey);
    Widget card(String label, Color marker, Color track, Color? zone, double at) => KitCard(
      palette: _grey,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.science_outlined, size: 20, color: _purple),
              const SizedBox(width: 8),
              const KitBar(_grey, width: 120, height: 14),
              const Spacer(),
              const KitBar(_grey, width: 80),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('— —', style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
              const Spacer(),
              SizedBox(
                width: 130,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(label, style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    KitRangeBar(
                      position: at,
                      marker: marker,
                      track: track,
                      zone: zone,
                      zoneFrom: 0.2,
                      zoneTo: 0.8,
                      markerSize: 14,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
    return KitScaffold(
      palette: _grey,
      title: l.previewLabTitle,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10, top: 6),
          child: Text(l.labPast12, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
        ),
        card(l.rangeIn, _lime, const Color(0xFFE4F2C4), const Color(0xFFD3EC9B), 0.5),
        card(l.rangeBelow, _blue, const Color(0xFFE2ECFB), null, 0.18),
        card(l.rangeAbove, _rose, const Color(0xFFFBD5DC), const Color(0xFFF9C5CF), 0.88),
      ],
    );
  }
}

/// A result over time (design 18, middle): the range, a floating-bar chart, period chips and a highlight.
class ResultTrendPreview extends StatelessWidget {
  const ResultTrendPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = kitThemeData(context, _grey);
    const bars = [
      [0.10, 0.22, 0.25], [0.14, 0.30, 0.30], [0.20, 0.44, 0.35], [0.32, 0.56, 0.45], [0.40, 0.62, 0.50],
      [0.52, 0.80, 0.95], [0.46, 0.66, 0.55], [0.34, 0.50, 0.40], [0.24, 0.36, 0.35], [0.12, 0.26, 0.25],
    ];
    return KitScaffold(
      palette: _grey,
      title: l.trendTitle,
      children: [
        Text(l.trendRange, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Row(
          children: [
            Container(
              width: 24,
              height: 36,
              decoration: BoxDecoration(color: _purple, borderRadius: BorderRadius.circular(6)),
              child: const Icon(Icons.science, color: Colors.white, size: 16),
            ),
            const SizedBox(width: 12),
            Text('— — — —', style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
          ],
        ),
        const SizedBox(height: 8),
        const KitBar(_grey, width: 150),
        const SizedBox(height: 14),
        KitCard(
          palette: _grey,
          padding: const EdgeInsets.fromLTRB(0, 0, 0, 14),
          child: Column(
            children: [
              SizedBox(
                height: 220,
                child: CustomPaint(
                  painter: DashedGridPainter(color: const Color(0xFFD4D4D8), columns: 6, rows: 3),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < bars.length; i++)
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, box) => Stack(
                              children: [
                                Positioned(
                                  left: 6,
                                  right: 6,
                                  top: box.maxHeight * (1 - bars[i][1]),
                                  height: box.maxHeight * (bars[i][1] - bars[i][0]),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: _purple.withValues(alpha: bars[i][2]),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: _grey.chip.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    for (final (i, label) in [
                      l.hsPeriodDay,
                      l.hsPeriodWeek,
                      l.hsPeriodMonth,
                      l.hsPeriodYear,
                      l.periodAll,
                    ].indexed)
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: i == 1 ? Colors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          alignment: Alignment.center,
                          child: FittedBox(
                            child: Text(
                              label,
                              style: TextStyle(
                                fontWeight: i == 1 ? FontWeight.w700 : FontWeight.w500,
                                color: i == 1 ? _grey.ink : _grey.inkSoft,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 10),
          child: Text(l.hsHighlights, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        ),
        KitCard(
          palette: _grey,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.science_outlined, size: 18, color: _purple),
                        SizedBox(width: 6),
                        KitBar(_grey, width: 90, height: 14),
                      ],
                    ),
                    SizedBox(height: 12),
                    KitBar(_grey, width: 150),
                    SizedBox(height: 8),
                    KitBar(_grey, width: 110),
                  ],
                ),
              ),
              SizedBox(
                width: 110,
                child: Column(
                  children: [
                    Text(l.rangeBelow, style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    const KitRangeBar(position: 0.2, marker: _blue, track: Color(0xFFE2ECFB), markerSize: 14),
                    const SizedBox(height: 12),
                    Text(l.rangeIn, style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    const KitRangeBar(
                      position: 0.55,
                      marker: _lime,
                      track: Color(0xFFE4F2C4),
                      zone: Color(0xFFD3EC9B),
                      markerSize: 14,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Medication record (design 18, right): category chips, a legend, and a month-by-medicine grid. Cells are empty
/// outlines: nothing says a dose was taken or missed.
class MedicationRecordPreview extends StatelessWidget {
  const MedicationRecordPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final months = [for (var m = 1; m <= 8; m++) DateFormat.MMM(locale).format(DateTime(2026, m))];
    const colors = [Color(0xFF2B2F2B), _lime, _yellow, Color(0xFFFB7185)];
    Widget chipLabel(String text, {bool selected = false}) => Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFFE5E5E5) : Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
    return KitScaffold(
      palette: _grey,
      title: l.previewMedicationTitle,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          child: Row(
            children: [
              chipLabel(l.filterAll, selected: true),
              chipLabel(l.medAntibiotics),
              chipLabel(l.medAntacids),
              chipLabel(l.medInhalers),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: const Icon(Icons.wifi_tethering, color: Color(0xFF6B706B)),
            ),
            const SizedBox(width: 12),
            for (final c in colors.take(3)) ...[
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: c, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              const KitBar(_grey, width: 56, height: 12),
              const SizedBox(width: 12),
            ],
          ],
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(20),
          ),
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Stack(
            children: [
              Positioned.fill(
                left: 60,
                child: Row(
                  children: [
                    for (final c in colors)
                      Expanded(
                        child: Center(child: Container(width: 4, color: c.withValues(alpha: 0.25))),
                      ),
                  ],
                ),
              ),
              Column(
                children: [
                  for (final m in months)
                    SizedBox(
                      height: 62,
                      child: Row(
                        children: [
                          SizedBox(
                            width: 60,
                            child: Padding(
                              padding: const EdgeInsets.only(left: 14),
                              child: Text(m, style: TextStyle(color: _grey.inkSoft)),
                            ),
                          ),
                          for (final c in colors)
                            Expanded(
                              child: Center(
                                child: Container(
                                  width: 26,
                                  height: 26,
                                  decoration: BoxDecoration(
                                    color: c.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

const _teal = KitPalette(
  bg: Color(0xFFF1F5F9),
  card: Colors.white,
  ink: Color(0xFF1E293B),
  inkSoft: Color(0xFF64748B),
  primary: Color(0xFF0F9488),
  onPrimary: Colors.white,
  chip: Color(0xFFE2E8F0),
  cardRadius: 24,
);

/// Health status and the latest report analysis (design 24): a teal status card, two tabs and one card per measure with
/// a range bar. The status, the values and the Normal / Abnormal chips are not drawn as facts: they are dashes and bars.
class HealthStatusPreview extends StatelessWidget {
  const HealthStatusPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = kitThemeData(context, _teal);
    Widget metric(Color dot, double at) => KitCard(
      palette: _teal,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
              ),
              const SizedBox(width: 12),
              const KitBar(_teal, width: 110, height: 16),
              const Spacer(),
              KitBar(_teal, width: 78, height: 28, color: dot.withValues(alpha: 0.14)),
            ],
          ),
          const SizedBox(height: 14),
          Text('— —', style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          KitRangeBar(position: at, marker: dot, track: const Color(0xFFE2E8F0), height: 8, markerSize: 14),
          const SizedBox(height: 8),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [KitBar(_teal, width: 24, height: 10), KitBar(_teal, width: 24, height: 10)],
          ),
        ],
      ),
    );
    return KitScaffold(
      palette: _teal,
      title: '',
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(color: _teal.primary, borderRadius: BorderRadius.circular(28)),
          child: Row(
            children: [
              Container(
                width: 74,
                height: 74,
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.22), shape: BoxShape.circle),
                child: const Icon(Icons.monitor_heart_outlined, color: Colors.white, size: 38),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.hsOverallCaps,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: Colors.white70,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '— —',
                      style: theme.textTheme.headlineMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(l.hsBasedOn, style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white70)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(14)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.description_outlined, size: 20, color: _teal.primary),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          l.hsTabAnalytics,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: _teal.primary, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.bar_chart, size: 20, color: _teal.inkSoft),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        l.hsTabCompare,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: _teal.inkSoft, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 18),
          child: Text(l.hsLatest, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        ),
        Container(
          padding: const EdgeInsets.all(20),
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(color: _teal.primary, borderRadius: BorderRadius.circular(22)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.hsLatestCard,
                style: theme.textTheme.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              KitBar(_teal, width: 100, height: 12, color: Colors.white.withValues(alpha: 0.4)),
            ],
          ),
        ),
        metric(const Color(0xFFEF4444), 0.98),
        metric(const Color(0xFF10B981), 0.35),
        metric(const Color(0xFF10B981), 0.6),
      ],
    );
  }
}
