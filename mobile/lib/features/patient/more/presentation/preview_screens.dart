import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/preview_widgets.dart';

// Layout-only screens. Each one draws a design that has no backend yet. They make no network calls, hold no
// data, and sit inside [PreviewScaffold], which shows the "not available yet" banner and makes the body inert.
// When a backend exists for one of them, replace the screen; do not add calls here.

/// Health survey (designs 4 and 5): height, pain areas, diagnosis, treatment, goals.
class HealthSurveyPreview extends StatelessWidget {
  const HealthSurveyPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return PreviewScaffold(
      title: l.previewSurveyTitle,
      bottom: FilledButton(onPressed: null, child: Text(l.continueLabel)),
      children: [
        Text(l.previewSurveyHeight, style: theme.textTheme.titleLarge),
        const SizedBox(height: AfyaSpacing.m),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 0, label: Text('cm')),
            ButtonSegment(value: 1, label: Text('ft')),
          ],
          selected: const {0},
          onSelectionChanged: null,
        ),
        const SizedBox(height: AfyaSpacing.m),
        Center(child: Text('— — —', style: theme.textTheme.displayMedium)),
        SectionHeader(l.previewSurveyPain),
        Wrap(
          spacing: AfyaSpacing.s,
          runSpacing: AfyaSpacing.s,
          children: [
            for (final label in [l.bodyHead, l.bodyChest, l.bodyAbdomen, l.bodyBack, l.bodyArms, l.bodyLegs])
              FilterChip(label: Text(label), selected: false, onSelected: null),
          ],
        ),
        SectionHeader(l.previewSurveyGoals),
        for (var i = 0; i < 3; i++) const SkeletonCard(title: '', lines: 1),
      ],
    );
  }
}

/// Health summary hub and medical categories (design 7).
class HealthSummaryPreview extends StatelessWidget {
  const HealthSummaryPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tiles = [
      (l.catMedical, Icons.medical_information_outlined),
      (l.catPersonal, Icons.person_outline),
      (l.catLifestyle, Icons.spa_outlined),
      (l.catActivity, Icons.directions_walk),
    ];
    return PreviewScaffold(
      title: l.previewHealthTitle,
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: AfyaSpacing.s,
          crossAxisSpacing: AfyaSpacing.s,
          childAspectRatio: 1.4,
          children: [
            for (final t in tiles)
              Card(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [Icon(t.$2, size: 32), const SizedBox(height: 6), Text(t.$1)],
                  ),
                ),
              ),
          ],
        ),
        SectionHeader(l.catMedical),
        for (final c in [
          l.medConditions,
          l.medAllergies,
          l.medMedications,
          l.medVaccinations,
          l.medFamily,
          l.medSurgery,
        ])
          Card(
            child: ListTile(title: Text(c), trailing: const Skeleton(width: 28, height: 14)),
          ),
      ],
    );
  }
}

/// Lab results (design one, screen 10): one result card with its status, the results table and the download button.
/// Values are bars, never numbers: nothing here is data.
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

/// Medication record by month (design 9).
class MedicationRecordPreview extends StatelessWidget {
  const MedicationRecordPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return PreviewScaffold(
      title: l.previewMedicationTitle,
      children: [
        for (var m = 0; m < 2; m++) ...[
          const Skeleton(width: 90, height: 16),
          const SizedBox(height: AfyaSpacing.s),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            children: [for (var i = 0; i < 28; i++) const Skeleton(height: 28, radius: 14)],
          ),
          const SizedBox(height: AfyaSpacing.m),
        ],
      ],
    );
  }
}

/// Prescriptions list, one prescription with its steps, the QR to show at a pharmacy, refill and help (designs
/// 10, 15, 22 and the pharmacy flow).
class PrescriptionsPreview extends StatelessWidget {
  const PrescriptionsPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return PreviewScaffold(
      title: l.previewPrescriptionsTitle,
      children: [
        Wrap(
          spacing: AfyaSpacing.s,
          children: [
            ChoiceChip(label: Text(l.chipNew), selected: true, onSelected: null),
            ChoiceChip(label: Text(l.chipActive), selected: false, onSelected: null),
            ChoiceChip(label: Text(l.chipOffers), selected: false, onSelected: null),
          ],
        ),
        const SizedBox(height: AfyaSpacing.m),
        SkeletonCard(title: l.previewMedicine, lines: 2, leading: const Icon(Icons.medication_outlined)),
        const SizedBox(height: AfyaSpacing.s),
        SkeletonCard(title: l.previewMedicine, lines: 2, leading: const Icon(Icons.medication_outlined)),
        SectionHeader(l.previewProgress),
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              Expanded(child: LinearProgressIndicator(value: i < 2 ? 1 : 0, minHeight: 6)),
              if (i < 3) const SizedBox(width: 6),
            ],
          ],
        ),
        SectionHeader(l.previewQrTitle),
        Center(
          child: Container(
            width: 160,
            height: 160,
            decoration: BoxDecoration(
              border: Border.all(color: Theme.of(context).colorScheme.outline),
              borderRadius: BorderRadius.circular(AfyaSpacing.radius),
            ),
            child: const Icon(Icons.qr_code_2, size: 96),
          ),
        ),
        const SizedBox(height: AfyaSpacing.m),
        FilledButton(onPressed: null, child: Text(l.previewSendPharmacies)),
        const SizedBox(height: AfyaSpacing.s),
        OutlinedButton(onPressed: null, child: Text(l.previewRefill)),
      ],
    );
  }
}

/// Video call controls and chat thread (designs 6 and 18).
class TelehealthPreview extends StatelessWidget {
  const TelehealthPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return PreviewScaffold(
      title: l.previewTelehealthTitle,
      children: [
        Container(
          height: 260,
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AfyaSpacing.radius),
          ),
          child: const Center(child: Icon(Icons.videocam_outlined, size: 64)),
        ),
        const SizedBox(height: AfyaSpacing.m),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (final i in [
              Icons.mic_none,
              Icons.videocam_outlined,
              Icons.cameraswitch_outlined,
              Icons.chat_bubble_outline,
            ])
              CircleAvatar(radius: 26, child: Icon(i)),
            CircleAvatar(
              radius: 26,
              backgroundColor: scheme.error,
              child: Icon(Icons.call_end, color: scheme.onError),
            ),
          ],
        ),
        SectionHeader(l.previewChatTitle),
        const Skeleton(width: 220, height: 36, radius: 18),
        const SizedBox(height: 6),
        const Align(alignment: Alignment.centerRight, child: Skeleton(width: 180, height: 36, radius: 18)),
        const SizedBox(height: AfyaSpacing.s),
        TextField(enabled: false, decoration: InputDecoration(hintText: l.previewMessageHint)),
      ],
    );
  }
}

/// Queue status (design one, screen 9; design 26): a blue live-update header, the big number, who is being served and
/// the progress dots. Numbers are placeholders ("- - -"): there is no queue in the API.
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

/// Create a prescription (design 25), shown in the provider area as a disabled form.
class CreatePrescriptionPreview extends StatelessWidget {
  const CreatePrescriptionPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return PreviewScaffold(
      title: l.previewCreatePrescriptionTitle,
      bottom: FilledButton(onPressed: null, child: Text(l.previewCreateAction)),
      children: [
        TextField(enabled: false, decoration: InputDecoration(labelText: l.previewMedicineName)),
        const SizedBox(height: AfyaSpacing.m),
        TextField(enabled: false, decoration: InputDecoration(labelText: l.previewDose)),
        const SizedBox(height: AfyaSpacing.m),
        Wrap(
          spacing: AfyaSpacing.s,
          children: [
            for (final t in [l.timeMorning, l.timeNoon, l.timeEvening])
              FilterChip(label: Text(t), selected: false, onSelected: null),
          ],
        ),
        const SizedBox(height: AfyaSpacing.m),
        SegmentedButton<int>(
          segments: [
            ButtonSegment(value: 0, label: Text(l.foodBefore)),
            ButtonSegment(value: 1, label: Text(l.foodAfter)),
          ],
          selected: const {0},
          onSelectionChanged: null,
        ),
        const SizedBox(height: AfyaSpacing.m),
        TextField(
          enabled: false,
          minLines: 2,
          maxLines: 3,
          decoration: InputDecoration(labelText: l.fieldNoteOptional),
        ),
        const SizedBox(height: AfyaSpacing.s),
        TextButton.icon(onPressed: null, icon: const Icon(Icons.add), label: Text(l.previewAnotherMedicine)),
      ],
    );
  }
}
