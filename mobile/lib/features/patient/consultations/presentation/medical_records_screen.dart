import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../more/presentation/preview_screens.dart';
import '../../prescriptions/presentation/prescriptions_screen.dart';
import 'visit_history_screen.dart';

/// Medical records hub (design one, screen 11): four tiles. Visit history is wired to the encounters API; the other
/// three open layout-only screens because the backend has no prescriptions, lab results or imaging yet.
class MedicalRecordsScreen extends StatelessWidget {
  const MedicalRecordsScreen({super.key});

  void _open(BuildContext context, Widget screen) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget tile(
      IconData icon,
      String title,
      String hint,
      Widget screen, {
      bool soon = false,
    }) => SoftCard(
      onTap: () => _open(context, screen),
      padding: const EdgeInsets.all(AfyaSpacing.m),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleIcon(icon, size: 56),
          const SizedBox(height: AfyaSpacing.s + 2),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 2),
          Text(
            soon ? '$hint · ${l.soon}' : hint,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: theme.textTheme.labelSmall?.copyWith(
              color: AfyaColors.inkHint,
            ),
          ),
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l.recordsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          TileGrid(
            columns: 2,
            spacing: AfyaSpacing.m,
            children: [
              tile(
                Icons.event_note_outlined,
                l.visitHistoryTitle,
                l.recordsVisitsHint,
                const VisitHistoryScreen(),
              ),
              tile(
                Icons.receipt_long_outlined,
                l.previewPrescriptionsTitle,
                l.recordsPrescriptionsHint,
                const PrescriptionsScreen(),
              ),
              tile(
                Icons.biotech_outlined,
                l.previewLabTitle,
                l.recordsLabHint,
                const LabResultsPreview(),
                soon: true,
              ),
              tile(
                Icons.hub_outlined,
                l.recordsRadiology,
                l.recordsRadiologyHint,
                const RadiologyPreview(),
                soon: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
