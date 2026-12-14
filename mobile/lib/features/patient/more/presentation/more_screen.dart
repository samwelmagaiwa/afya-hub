import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../consultations/presentation/visit_history_screen.dart';
import '../../nursing_services/presentation/nursing_catalogue_screen.dart';
import 'preview_screens.dart';

/// Everything the patient can open beyond the five tabs: the parts that work (visit history, nursing services)
/// first, then the designs that have no backend yet, each marked with a "soon" chip and opening an inert preview.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget soon(IconData icon, String title, Widget screen) => CardTile(
          leading: Icon(icon),
          title: title,
          trailing: StatusChip(label: l.soon),
          onTap: () => _open(context, screen),
        );
    return Scaffold(
      appBar: AppBar(title: Text(l.moreTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          SectionHeader(l.moreAvailable),
          CardTile(
            leading: const Icon(Icons.history),
            title: l.visitHistoryTitle,
            subtitle: l.visitHistoryHint,
            onTap: () => _open(context, const VisitHistoryScreen()),
          ),
          CardTile(
            leading: const Icon(Icons.healing_outlined),
            title: l.nursingTitle,
            subtitle: l.nursingHint,
            onTap: () => _open(context, const NursingCatalogueScreen()),
          ),
          SectionHeader(l.moreSoon),
          soon(Icons.assignment_outlined, l.previewSurveyTitle, const HealthSurveyPreview()),
          soon(Icons.monitor_heart_outlined, l.previewHealthTitle, const HealthSummaryPreview()),
          soon(Icons.science_outlined, l.previewLabTitle, const LabResultsPreview()),
          soon(Icons.medication_outlined, l.previewMedicationTitle, const MedicationRecordPreview()),
          soon(Icons.receipt_long_outlined, l.previewPrescriptionsTitle, const PrescriptionsPreview()),
          soon(Icons.videocam_outlined, l.previewTelehealthTitle, const TelehealthPreview()),
          soon(Icons.format_list_numbered, l.previewQueueTitle, const QueuePreview()),
        ],
      ),
    );
  }
}
