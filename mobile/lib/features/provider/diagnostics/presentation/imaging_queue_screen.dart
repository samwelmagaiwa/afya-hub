import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/constants/east_africa_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/diagnostics_models.dart';
import '../../../../shared/models/pharmacy_models.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/private_text_field.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../common/diagnostics/presentation/result_views.dart';
import 'work_place_queue.dart';

final _centresProvider = FutureProvider.autoDispose<List<MyPharmacy>>(
  (ref) => ref.watch(diagnosticsRepositoryProvider).myRadiologyCentres(),
);

final imagingQueueProvider = FutureProvider.autoDispose.family<List<ImagingOrder>, String>(
  (ref, facilityId) => ref.watch(diagnosticsRepositoryProvider).imagingQueue(facilityId),
);

/// The work waiting at the radiology centre of the signed-in person. Patients are Patient IDs.
class ImagingQueueScreen extends ConsumerWidget {
  const ImagingQueueScreen({super.key, required this.reporter});

  /// A doctor reports; a radiographer schedules and performs. The server decides again.
  final bool reporter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return WorkPlaceQueue<ImagingOrder>(
      title: l.dxImagingWork,
      noWorkplace: l.dxNoWorkplace,
      empty: l.dxQueueEmpty,
      places: _centresProvider,
      queue: (facilityId) => imagingQueueProvider(facilityId),
      itemTitle: (o) => l.patientReference(o.patientId),
      itemSubtitle: (context, o) => o.examinationName,
      itemStatus: (o) => (o.status.label(l), o.status.tone),
      open: (facilityId, o) => ImagingWorkScreen(facilityId: facilityId, orderId: o.id, reporter: reporter),
    );
  }
}

class ImagingWorkScreen extends ConsumerStatefulWidget {
  const ImagingWorkScreen({super.key, required this.facilityId, required this.orderId, required this.reporter});

  final String facilityId;
  final String orderId;
  final bool reporter;

  @override
  ConsumerState<ImagingWorkScreen> createState() => _ImagingWorkScreenState();
}

class _ImagingWorkScreenState extends ConsumerState<ImagingWorkScreen> {
  bool _busy = false;
  String? _error;

  Future<void> _send(Future<Object> Function() work) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await work();
    } catch (e) {
      if (mounted) setState(() => _error = failureMessage(l, e, ruleViolation: l.dxChanged, notFound: l.dxChanged));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        ref.invalidate(imagingQueueProvider(widget.facilityId));
      }
    }
  }

  /// Chosen and sent in East Africa Time, whatever zone the phone is set to.
  Future<void> _schedule(ImagingOrder o) async {
    final today = toEat(DateTime.now());
    final first = DateTime(today.year, today.month, today.day);
    final day = await showDatePicker(
      context: context,
      initialDate: first.add(const Duration(days: 1)),
      firstDate: first,
      lastDate: first.add(const Duration(days: 179)),
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 9, minute: 0));
    if (time == null || !mounted) return;
    final when = DateTime.utc(day.year, day.month, day.day, time.hour, time.minute).subtract(eastAfricaOffset);
    await _send(() => ref.read(diagnosticsRepositoryProvider).scheduleImaging(o.id, when));
  }

  Future<void> _performed(ImagingOrder o) async {
    final l = AppLocalizations.of(context);
    final ok = await confirmAction(context, title: l.dxPerformed, body: l.dxSafetyBody, action: l.dxSafetyConfirm);
    if (ok && mounted) await _send(() => ref.read(diagnosticsRepositoryProvider).recordPerformed(o.id));
  }

  Future<void> _write(ImagingOrder o) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => WriteReportScreen(order: o)));
    if (mounted) ref.invalidate(imagingQueueProvider(widget.facilityId));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.dxImagingWork)),
      body: AsyncBody<List<ImagingOrder>>(
        value: ref.watch(imagingQueueProvider(widget.facilityId)),
        onRetry: () => ref.invalidate(imagingQueueProvider(widget.facilityId)),
        data: (orders) {
          final o = orders.where((o) => o.id == widget.orderId).firstOrNull;
          if (o == null) return EmptyView(icon: Icons.image_search_outlined, title: l.dxQueueEmpty);
          final waiting = o.status == ImagingOrderStatus.ordered || o.status == ImagingOrderStatus.scheduled;
          final done = o.status == ImagingOrderStatus.performed || o.status == ImagingOrderStatus.reported;
          return ListView(
            padding: const EdgeInsets.all(AfyaSpacing.screen),
            children: [
              Text(l.patientReference(o.patientId), style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: AfyaSpacing.s),
              if (_error != null) ...[InlineMessage(_error!), const SizedBox(height: AfyaSpacing.s)],
              ImagingOrderCard(order: o),
              if (!widget.reporter && waiting) ...[
                BusyButton(label: l.dxPerformed, busy: _busy, onPressed: () => _performed(o)),
                TextButton(onPressed: _busy ? null : () => _schedule(o), child: Text(l.dxSchedule)),
              ],
              if (widget.reporter && done)
                BusyButton(
                  label: o.status == ImagingOrderStatus.reported ? l.dxReplaceReport : l.dxWriteReport,
                  busy: _busy,
                  onPressed: () => _write(o),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Writing a report signs it. Nothing of it is kept on the phone.
class WriteReportScreen extends ConsumerStatefulWidget {
  const WriteReportScreen({super.key, required this.order});

  final ImagingOrder order;

  @override
  ConsumerState<WriteReportScreen> createState() => _WriteReportScreenState();
}

class _WriteReportScreenState extends ConsumerState<WriteReportScreen> {
  /// The server's rule for a study identifier.
  static final _studyPattern = RegExp(r'^[A-Za-z0-9._-]{1,64}$');

  // Replacing a report starts from what it says now.
  late final _study = TextEditingController(text: widget.order.report?.studyId);
  late final _findings = TextEditingController(text: widget.order.report?.findings);
  late final _conclusion = TextEditingController(text: widget.order.report?.conclusion);
  String? _correction;
  bool _busy = false;
  String? _error;

  bool get _correcting => widget.order.report != null;

  @override
  void dispose() {
    _study.dispose();
    _findings.dispose();
    _conclusion.dispose();
    super.dispose();
  }

  Future<void> _sign() async {
    if (_busy) return;
    // Close the keyboard, or it covers the message saying what is wrong.
    FocusManager.instance.primaryFocus?.unfocus();
    final l = AppLocalizations.of(context);
    final study = _study.text.trim();
    if (!_studyPattern.hasMatch(study)) {
      setState(() => _error = l.dxStudyInvalid);
      return;
    }
    if (_findings.text.trim().isEmpty || _conclusion.text.trim().isEmpty) {
      setState(() => _error = l.dxReportRequired);
      return;
    }
    if (_correcting && _correction == null) {
      setState(() => _error = l.dxReasonRequired);
      return;
    }
    setState(() => _error = null);
    // Two buttons, so that "critical" is always a deliberate answer and never a default.
    final critical = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.dxSign),
        content: Text(l.dxSignBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l.dxSignCritical)),
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l.dxSignNormal)),
        ],
      ),
    );
    if (critical == null || !mounted) return;
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(diagnosticsRepositoryProvider).writeReport(
        widget.order.id,
        studyId: study,
        findings: _findings.text.trim(),
        conclusion: _conclusion.text.trim(),
        critical: critical,
        correctionReason: _correcting ? _correction : null,
      );
      if (mounted) navigator.pop();
    } catch (e) {
      if (mounted) setState(() => _error = failureMessage(l, e, ruleViolation: l.dxReportRefused, notFound: l.dxChanged));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.order.examinationName)),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          PrivateTextField(controller: _study, label: l.dxStudyId, maxLength: 64),
          PrivateTextField(controller: _findings, label: l.dxFindings, maxLength: 8000, maxLines: 8),
          PrivateTextField(controller: _conclusion, label: l.dxConclusion, maxLength: 2000, maxLines: 4),
          if (_correcting)
            DropdownButtonFormField<String>(
              initialValue: _correction,
              isExpanded: true,
              decoration: InputDecoration(labelText: l.dxCorrectionReason),
              items: [
                for (final r in {
                  'ENTRY_ERROR': l.dxCorrectionEntry,
                  'FURTHER_REVIEW': l.dxCorrectionReview,
                  'WRONG_IMAGES': l.dxCorrectionImages,
                  'NEW_INFORMATION': l.dxCorrectionNew,
                  'OTHER': l.dxOther,
                }.entries)
                  DropdownMenuItem(value: r.key, child: Text(r.value)),
              ],
              onChanged: (v) => setState(() => _correction = v),
            ),
          if (_error != null) ...[const SizedBox(height: AfyaSpacing.s), InlineMessage(_error!)],
          const SizedBox(height: AfyaSpacing.m),
          BusyButton(label: l.dxSign, busy: _busy, onPressed: _sign),
        ],
      ),
    );
  }
}
