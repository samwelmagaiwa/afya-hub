import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../diagnostics/presentation/my_imaging_screen.dart';
import '../../diagnostics/presentation/my_lab_screen.dart';
import '../../prescriptions/presentation/prescriptions_screen.dart';
import 'visit_history_screen.dart';

/// Medical records hub (design one, screen 11): visit history, prescriptions, lab results and imaging reports.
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
      Widget screen,
    ) => SoftCard(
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
            hint,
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
                const MyLabScreen(),
              ),
              tile(
                Icons.hub_outlined,
                l.recordsRadiology,
                l.recordsRadiologyHint,
                const MyImagingScreen(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
