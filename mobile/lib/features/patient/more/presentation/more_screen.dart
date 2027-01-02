import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../consultations/presentation/visit_history_screen.dart';
import '../../follow_up/presentation/follow_ups_screen.dart';
import '../../nursing_services/presentation/nursing_catalogue_screen.dart';
import '../../pharmacy/presentation/medicine_search_screen.dart';
import '../../pharmacy/presentation/my_orders_screen.dart';
import '../../diagnostics/presentation/my_imaging_screen.dart';
import '../../diagnostics/presentation/my_lab_screen.dart';
import '../../pharmacy/presentation/pharmacy_shares_screen.dart';
import '../../prescriptions/presentation/prescriptions_screen.dart';
import 'kit_care_screens.dart';
import 'kit_more_screens.dart';
import 'kit_results_screens.dart';
import 'preview_screens.dart';
import 'preview_screens_extra.dart';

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
          leading: CircleIcon(icon, size: 44),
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
            leading: const CircleIcon(Icons.history, size: 44),
            title: l.visitHistoryTitle,
            subtitle: l.visitHistoryHint,
            onTap: () => _open(context, const VisitHistoryScreen()),
          ),
          CardTile(
            leading: const CircleIcon(Icons.healing_outlined, size: 44),
            title: l.nursingTitle,
            subtitle: l.nursingHint,
            onTap: () => _open(context, const NursingCatalogueScreen()),
          ),
          CardTile(
            leading: const CircleIcon(Icons.event_repeat, size: 44),
            title: l.fuTitle,
            subtitle: l.fuHint,
            onTap: () => _open(context, const FollowUpsScreen()),
          ),
          CardTile(
            leading: const CircleIcon(Icons.local_pharmacy_outlined, size: 44),
            title: l.phTitle,
            subtitle: l.phHint,
            onTap: () => _open(context, const PharmacySharesScreen()),
          ),
          CardTile(
            leading: const CircleIcon(Icons.medication_outlined, size: 44),
            title: l.msTitle,
            subtitle: l.msHint,
            onTap: () => _open(context, const MedicineSearchScreen()),
          ),
          CardTile(
            leading: const CircleIcon(Icons.shopping_bag_outlined, size: 44),
            title: l.odMineTitle,
            subtitle: l.odMineHint,
            onTap: () => _open(context, const MyOrdersScreen()),
          ),
          CardTile(
            leading: const CircleIcon(Icons.science_outlined, size: 44),
            title: l.dxMyLab,
            subtitle: l.dxMyLabHint,
            onTap: () => _open(context, const MyLabScreen()),
          ),
          CardTile(
            leading: const CircleIcon(Icons.image_search_outlined, size: 44),
            title: l.dxMyImaging,
            subtitle: l.dxMyImagingHint,
            onTap: () => _open(context, const MyImagingScreen()),
          ),
          CardTile(
            leading: const CircleIcon(Icons.receipt_long_outlined, size: 44),
            title: l.previewPrescriptionsTitle,
            subtitle: l.recordsPrescriptionsHint,
            onTap: () => _open(context, const PrescriptionsScreen()),
          ),
          SectionHeader(l.moreSoon),
          soon(Icons.assignment_outlined, l.previewSurveyTitle, const HealthSurveyPreview()),
          soon(Icons.monitor_heart_outlined, l.previewHealthTitle, const HealthSummaryPreview()),
          soon(Icons.medication_outlined, l.previewMedicationTitle, const MedicationRecordPreview()),
          soon(Icons.videocam_outlined, l.previewTelehealthTitle, const TelehealthPreview()),
          soon(Icons.format_list_numbered, l.previewQueueTitle, const QueuePreview()),
          soon(Icons.monitor_heart, l.previewHealthStatusTitle, const HealthStatusPreview()),
          soon(Icons.folder_open_outlined, l.hubMedical, const MedicalCategoriesPreview()),
          soon(Icons.directions_walk, l.previewActivityTitle, const ActivityPreview()),
          soon(Icons.trending_up, l.trendTitle, const ResultTrendPreview()),
          soon(Icons.description_outlined, l.previewEPrescriptionTitle, const EPrescriptionPreview()),
          soon(Icons.medication_liquid_outlined, l.previewRxDetailTitle, const PrescriptionDetailPreview()),
          soon(Icons.notifications_active_outlined, l.previewRefillTitle, const RefillReminderPreview()),
          soon(Icons.support_agent, l.previewHelpTitle, const PrescriptionHelpPreview()),
          soon(Icons.qr_code_2, l.previewQrTitle, const PrescriptionQrPreview()),
          soon(Icons.how_to_reg_outlined, l.previewCheckInTitle, const CheckInPreview()),
          soon(Icons.videocam_outlined, l.previewTeleCheckTitle, const TeleCheckPreview()),
          soon(Icons.contact_phone_outlined, l.previewEmergencyContactTitle, const EmergencyContactPreview()),
          soon(Icons.privacy_tip_outlined, l.previewPrivacyTitle, const PrivacyCentrePreview()),
        ],
      ),
    );
  }
}
