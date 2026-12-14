import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/preview_widgets.dart';

/// Emergency contact (spec 4.1, step 6): optional, with the reason for asking stated first.
class EmergencyContactPreview extends StatelessWidget {
  const EmergencyContactPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return PreviewScaffold(
      title: l.previewEmergencyContactTitle,
      bottom: FilledButton(onPressed: null, child: Text(l.ecSave)),
      children: [
        SoftCard(
          color: AfyaColors.tint,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CircleIcon(Icons.contact_phone_outlined, size: 44, background: Colors.white),
              const SizedBox(width: AfyaSpacing.m),
              Expanded(child: Text(l.ecIntro)),
            ],
          ),
        ),
        const SizedBox(height: AfyaSpacing.m),
        TextField(enabled: false, decoration: InputDecoration(labelText: l.ecName)),
        const SizedBox(height: AfyaSpacing.m),
        TextField(enabled: false, decoration: InputDecoration(labelText: l.ecPhone)),
        const SizedBox(height: AfyaSpacing.m),
        TextField(enabled: false, decoration: InputDecoration(labelText: l.ecRelationship)),
      ],
    );
  }
}

/// Privacy centre (spec 4.1): the notice, permissions and a data request.
class PrivacyCentrePreview extends StatelessWidget {
  const PrivacyCentrePreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget row(IconData icon, String title, String body) => Padding(
      padding: const EdgeInsets.only(bottom: AfyaSpacing.s),
      child: SoftCard(
        child: Row(
          children: [
            CircleIcon(icon, size: 44),
            const SizedBox(width: AfyaSpacing.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleSmall),
                  Text(body, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return PreviewScaffold(
      title: l.previewPrivacyTitle,
      children: [
        row(Icons.policy_outlined, l.pcNotice, l.pcNoticeBody),
        row(Icons.privacy_tip_outlined, l.pcConsents, l.pcConsentsBody),
        row(Icons.download_outlined, l.pcRequest, l.pcRequestBody),
      ],
    );
  }
}

/// Pharmacy search (spec 8): strength, dosage form and pack size shown exactly, a prescription-required marker, stock
/// freshness and the pharmacist review states. Nothing here suggests an equivalent product.
class PharmacySearchPreview extends StatelessWidget {
  const PharmacySearchPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return PreviewScaffold(
      title: l.previewPharmacyTitle,
      children: [
        TextField(
          enabled: false,
          decoration: InputDecoration(hintText: l.phSearchHint, prefixIcon: const Icon(Icons.search)),
        ),
        const SizedBox(height: AfyaSpacing.m),
        SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const CircleIcon(Icons.medication_outlined, size: 44),
                  const SizedBox(width: AfyaSpacing.m),
                  Expanded(child: Text(l.previewMedicine, style: theme.textTheme.titleSmall)),
                  StatusChip(label: l.phRxRequired, tone: Tone.warning),
                ],
              ),
              const SizedBox(height: AfyaSpacing.m),
              for (final label in [l.phStrength, l.phForm, l.phPack, l.phStock]) ...[
                Row(
                  children: [
                    Text(label, style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft)),
                    const Spacer(),
                    const Skeleton(width: 70, height: 10),
                  ],
                ),
                const SizedBox(height: 6),
              ],
            ],
          ),
        ),
        SectionHeader(l.phReviewState),
        Wrap(
          spacing: AfyaSpacing.s,
          runSpacing: AfyaSpacing.s,
          children: [
            StatusChip(label: l.phStatusAwaiting, tone: Tone.warning),
            StatusChip(label: l.phStatusAccepted, tone: Tone.success),
            StatusChip(label: l.phStatusAlternative, tone: Tone.info),
            StatusChip(label: l.phStatusUnavailable, tone: Tone.danger),
          ],
        ),
      ],
    );
  }
}

/// Follow-up (spec 11): a neutral notice, a short question, the red-flag safety message, and the honest statement that a
/// professional reviews the answers and nobody is watching continuously.
class FollowUpPreview extends StatelessWidget {
  const FollowUpPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return PreviewScaffold(
      title: l.previewFollowUpTitle,
      bottom: FilledButton(onPressed: null, child: Text(l.continueLabel)),
      children: [
        SoftCard(
          color: AfyaColors.tint,
          child: Row(
            children: [
              const CircleIcon(Icons.notifications_active_outlined, size: 44, background: Colors.white),
              const SizedBox(width: AfyaSpacing.m),
              Expanded(child: Text(l.fuNotice, style: theme.textTheme.titleSmall)),
            ],
          ),
        ),
        const SizedBox(height: AfyaSpacing.m),
        Text(l.fuQuestion, style: theme.textTheme.titleMedium),
        const SizedBox(height: AfyaSpacing.s),
        Wrap(
          spacing: AfyaSpacing.s,
          children: [
            ChoiceChip(label: Text(l.fuBetter), selected: false, onSelected: null),
            ChoiceChip(label: Text(l.fuSame), selected: false, onSelected: null),
            ChoiceChip(label: Text(l.fuWorse), selected: false, onSelected: null),
          ],
        ),
        const SizedBox(height: AfyaSpacing.m),
        InlineMessage(l.fuRedFlag),
        const SizedBox(height: AfyaSpacing.m),
        StatusChip(label: l.fuReviewed, tone: Tone.neutral),
        const SizedBox(height: AfyaSpacing.s),
        Text(l.fuNoMonitoring, style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft)),
      ],
    );
  }
}

/// Before a video session (spec 10): camera, microphone and network checks, the waiting room with the fallback, and the
/// end-of-session next steps.
class TeleCheckPreview extends StatelessWidget {
  const TeleCheckPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget check(IconData icon, String label) => Padding(
      padding: const EdgeInsets.only(bottom: AfyaSpacing.s),
      child: SoftCard(
        padding: const EdgeInsets.symmetric(horizontal: AfyaSpacing.m, vertical: AfyaSpacing.s + 2),
        child: Row(
          children: [
            CircleIcon(icon, size: 40),
            const SizedBox(width: AfyaSpacing.m),
            Expanded(child: Text(label, style: theme.textTheme.titleSmall)),
            const Skeleton(width: 48, height: 12, radius: 6),
          ],
        ),
      ),
    );
    return PreviewScaffold(
      title: l.previewTeleCheckTitle,
      children: [
        check(Icons.videocam_outlined, l.tcCamera),
        check(Icons.mic_none, l.tcMic),
        check(Icons.network_check, l.tcNetwork),
        Text(l.tcPrivacy, style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft)),
        SectionHeader(l.tcWaiting),
        SoftCard(
          color: AfyaColors.tint,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.tcWaitingBody),
              const SizedBox(height: AfyaSpacing.s),
              Text(l.tcFallback, style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft)),
            ],
          ),
        ),
        SectionHeader(l.tcEnded),
        SkeletonCard(title: l.tcNextSteps, lines: 2, leading: const CircleIcon(Icons.flag_outlined, size: 44)),
      ],
    );
  }
}
