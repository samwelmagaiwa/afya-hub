import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/preview_widgets.dart';

/// Lab results (design one, screen 10, blue): one result card with its status, the results table and the download
/// button. Values are bars, never numbers: nothing here is data. The grey kit version of design 18 is
/// [LabResultsKitPreview].
class LabResultsPreview extends StatelessWidget {
  const LabResultsPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return PreviewScaffold(
      title: l.previewLabTitle,
      bottom: FilledButton.icon(
        onPressed: null,
        icon: const Icon(Icons.download_outlined),
        label: Text(l.previewDownloadReport),
      ),
      children: [
        SoftCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.previewLabResult, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 6),
                    const Skeleton(width: 130),
                  ],
                ),
              ),
              StatusChip(label: l.previewStatus, tone: Tone.success),
            ],
          ),
        ),
        SectionHeader(l.labResultsSummary),
        SoftCard(
          child: Column(
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const Divider(height: AfyaSpacing.l),
                Row(
                  children: [
                    const Skeleton(width: 110),
                    const Spacer(),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: const [Skeleton(width: 64), SizedBox(height: 6), Skeleton(width: 84, height: 10)],
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Imaging reports (design one, records tile "Radiology").
class RadiologyPreview extends StatelessWidget {
  const RadiologyPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return PreviewScaffold(
      title: l.recordsRadiology,
      children: [
        for (var i = 0; i < 3; i++) ...[
          SkeletonCard(title: l.recordsRadiology, leading: const CircleIcon(Icons.hub_outlined, size: 44)),
          const SizedBox(height: AfyaSpacing.s),
        ],
      ],
    );
  }
}

/// Queue status (design one, screen 9; design 26): a blue live-update header, the big number, who is being served and
/// the progress dots. Numbers are placeholders (dashes): there is no queue in the API.
class QueuePreview extends StatelessWidget {
  const QueuePreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return PreviewScaffold(
      title: l.previewQueueTitle,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                color: AfyaColors.primaryDeep,
                padding: const EdgeInsets.all(AfyaSpacing.m),
                child: Row(
                  children: [
                    const CircleIcon(
                      Icons.monitor_heart_outlined,
                      size: 40,
                      background: Color(0x33FFFFFF),
                      color: Colors.white,
                    ),
                    const SizedBox(width: AfyaSpacing.m - 4),
                    Text(l.queueLiveUpdate, style: theme.textTheme.titleSmall?.copyWith(color: Colors.white)),
                  ],
                ),
              ),
              Container(
                width: double.infinity,
                color: AfyaColors.tint,
                padding: const EdgeInsets.symmetric(vertical: AfyaSpacing.l),
                child: Column(
                  children: [
                    Text(
                      '— — —',
                      style: theme.textTheme.displayMedium?.copyWith(
                        color: AfyaColors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(l.previewQueueNumber, style: theme.textTheme.titleMedium?.copyWith(color: AfyaColors.primary)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AfyaSpacing.l),
        Center(child: Text(l.previewQueueNowServing, style: theme.textTheme.titleMedium)),
        const SizedBox(height: AfyaSpacing.m),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 4; i++) ...[
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < 2 ? AfyaColors.primary : Colors.white,
                  border: Border.all(color: i < 3 ? AfyaColors.primary : AfyaColors.hairline, width: 2),
                ),
                child: i < 2 ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
              ),
              if (i < 3) Container(width: 28, height: 2, color: i < 2 ? AfyaColors.primary : AfyaColors.hairline),
            ],
          ],
        ),
        const SizedBox(height: AfyaSpacing.l),
        Container(
          padding: const EdgeInsets.all(AfyaSpacing.m),
          decoration: BoxDecoration(color: AfyaColors.field, borderRadius: BorderRadius.circular(14)),
          child: Text(
            l.previewYourTurn,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: AfyaColors.primary),
          ),
        ),
      ],
    );
  }
}
