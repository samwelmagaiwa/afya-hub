import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/diagnostics_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';

/// One referral for tests with whatever this reader may see. [action] adds a button under a test.
class LabOrderCard extends StatelessWidget {
  const LabOrderCard({super.key, required this.order, this.action, this.footer});

  final LabOrder order;
  final Widget? Function(LabOrderTest test)? action;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SoftCard(
      margin: const EdgeInsets.only(bottom: AfyaSpacing.s + 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(order.laboratoryName ?? l.dxLaboratory, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
          Text('${Fmt.dayAndTime(context, order.createdAt)} · ${order.clinicianName}', style: theme.textTheme.bodySmall),
          const SizedBox(height: 4),
          Align(alignment: Alignment.centerLeft, child: StatusChip(label: order.status.label(l), tone: order.status.tone)),
          for (final test in order.tests) ...[
            const Divider(),
            Text(test.name, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700)),
            if (test.result == null)
              Text(l.dxNoResult, style: theme.textTheme.bodySmall)
            else
              ..._result(context, l, test.result!),
            ?action?.call(test),
          ],
          ?footer,
        ],
      ),
    );
  }

  List<Widget> _result(BuildContext context, AppLocalizations l, LabResult r) => [
    if (r.critical) Align(alignment: Alignment.centerLeft, child: StatusChip(label: l.dxCritical, tone: Tone.danger)),
    if (!r.authorised) InlineMessage(l.dxAwaitingAuthorisation, tone: Tone.warning),
    // A patient is never sent an unacknowledged critical result, so only staff and clinicians see this.
    if (r.critical && r.authorised && !r.acknowledged) InlineMessage(l.dxNotAcknowledged, tone: Tone.warning),
    for (final v in r.values)
      Text([
        '${v.analyte}: ${v.value}${v.unit == null ? '' : ' ${v.unit}'}',
        if (v.referenceRange != null) l.dxReference(v.referenceRange!),
      ].join('  ·  ')),
    if (r.correctionReason != null) Text(l.dxCorrected, style: Theme.of(context).textTheme.bodySmall),
  ];
}

/// One imaging referral with whatever this reader may see.
class ImagingOrderCard extends StatelessWidget {
  const ImagingOrderCard({super.key, required this.order, this.footer});

  final ImagingOrder order;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final report = order.report;
    return SoftCard(
      margin: const EdgeInsets.only(bottom: AfyaSpacing.s + 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(order.examinationName, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
          Text('${order.centreName ?? l.dxCentre} · ${order.clinicianName}', style: theme.textTheme.bodySmall),
          const SizedBox(height: 4),
          Align(alignment: Alignment.centerLeft, child: StatusChip(label: order.status.label(l), tone: order.status.tone)),
          if (order.scheduledFor != null) Text(l.dxScheduledFor(Fmt.dayAndTime(context, order.scheduledFor!))),
          if (order.preparation != null && report == null) Text(l.dxPreparation(order.preparation!)),
          if (report != null) ...[
            const Divider(),
            if (report.critical)
              Align(alignment: Alignment.centerLeft, child: StatusChip(label: l.dxCritical, tone: Tone.danger)),
            if (report.critical && !report.acknowledged) InlineMessage(l.dxNotAcknowledged, tone: Tone.warning),
            Text(l.dxFindings, style: theme.textTheme.labelLarge),
            Text(report.findings),
            const SizedBox(height: 4),
            Text(l.dxConclusion, style: theme.textTheme.labelLarge),
            Text(report.conclusion),
            Text('${report.reporterName} · ${report.studyId}', style: theme.textTheme.bodySmall),
          ],
          ?footer,
        ],
      ),
    );
  }
}
