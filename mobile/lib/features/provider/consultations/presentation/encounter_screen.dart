import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/constants/idempotency.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/clinical_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';

import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/form_widgets.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../patient/consultations/presentation/visit_detail_screen.dart';
import '../../../patient/consultations/presentation/visit_history_screen.dart';
import '../../../patient/prescriptions/presentation/prescriptions_screen.dart';
import '../../diagnostics/presentation/referrals_screen.dart';
import '../../follow_up/presentation/care_episode_screen.dart';
import '../../prescriptions/presentation/issue_prescription_screen.dart';
import 'record_procedure_screen.dart';

/// The professional's consultation screen (design 25 "Create a prescription" is layout-only; this is the part the
/// backend has): write signed records, amend one, record a nursing procedure and complete the consultation. The
/// server decides who may do what; the buttons only follow the status.
class EncounterScreen extends ConsumerStatefulWidget {
  const EncounterScreen({super.key, required this.encounterId});

  final String encounterId;

  @override
  ConsumerState<EncounterScreen> createState() => _EncounterScreenState();
}

class _EncounterScreenState extends ConsumerState<EncounterScreen> {
  bool _busy = false;

  /// Only a doctor or a dentist can prescribe; the server decides again (`403` for anyone else).
  bool get _canPrescribe {
    final profession = ref.watch(accountContextProvider).asData?.value.professional?.profession;
    return profession == Profession.medicalPractitioner || profession == Profession.dentist;
  }

  void _reload() {
    ref.invalidate(visitBundleProvider(widget.encounterId));
    ref.invalidate(professionalEncountersProvider);
  }

  Future<void> _write({ClinicalRecord? amends}) async {
    final written = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _RecordSheet(encounterId: widget.encounterId, amends: amends),
    );
    if (written == true) _reload();
  }

  Future<void> _complete() async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.completeConsultationTitle),
        content: Text(l.completeConsultationBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.back)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.completeConsultationYes)),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      await ref.read(encounterRepositoryProvider).complete(widget.encounterId);
      _reload();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(failureMessage(l, e, conflict: l.completeConflict, ruleViolation: l.completeConflict))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(visitBundleProvider(widget.encounterId));
    return Scaffold(
      appBar: AppBar(title: Text(l.consultationTitle)),
      body: AsyncBody<VisitBundle>(
        value: value,
        onRetry: _reload,
        data: (b) {
          final open = b.encounter.status == EncounterStatus.inProgress;
          final nursing = b.encounter.family == ServiceFamily.nursing;
          return ListView(
            padding: const EdgeInsets.all(AfyaSpacing.screen),
            children: [
              GradientHeaderCard(
                leading: const CircleIcon(Icons.medical_services_outlined, size: 44, background: Colors.white),
                title: l.patientReference(b.encounter.subject.publicId),
                subtitle: Fmt.dayAndTime(context, b.encounter.startedAt),
                trailing: StatusChip(label: b.encounter.status.label(l), tone: b.encounter.status.tone),
              ),
              const SizedBox(height: AfyaSpacing.s),
              SoftCard(
                child: DetailRow(
                  icon: Icons.medical_services_outlined,
                  label: l.labelService,
                  value: '${b.encounter.family.label(l)} · ${b.encounter.mode.label(l)}',
                ),
              ),
              SectionHeader(
                l.recordsSection,
                trailing: TextButton.icon(
                  onPressed: () => _write(),
                  icon: const Icon(Icons.edit_note),
                  label: Text(l.recordWrite),
                ),
              ),
              if (!open) InlineMessage(l.completedOnlyAmend, tone: Tone.info),
              if (b.records.isEmpty)
                Text(l.recordsEmpty)
              else
                for (final r in b.records)
                  SoftCard(
                    margin: const EdgeInsets.only(bottom: AfyaSpacing.s),
                    padding: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(AfyaSpacing.m),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              StatusChip(label: r.type.label(l), tone: Tone.info),
                              if (r.amendsRecordId != null) ...[
                                const SizedBox(width: AfyaSpacing.s),
                                StatusChip(label: l.recordAmends, tone: Tone.warning),
                              ],
                              const Spacer(),
                              TextButton(onPressed: () => _write(amends: r), child: Text(l.recordAmend)),
                            ],
                          ),
                          const SizedBox(height: AfyaSpacing.s),
                          Text(r.body),
                          const SizedBox(height: AfyaSpacing.s),
                          Text(l.signedBy(r.authorName, Fmt.dayAndTime(context, r.signedAt)),
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ),
              if (!nursing && _canPrescribe) ...[
                SectionHeader(
                  l.prescriptionsTitle,
                  trailing: open
                      ? TextButton.icon(
                          onPressed: () async {
                            final done = await Navigator.of(context).push<bool>(
                              MaterialPageRoute(builder: (_) => IssuePrescriptionScreen(encounterId: widget.encounterId)),
                            );
                            if (done == true) {
                              ref.invalidate(encounterPrescriptionsProvider(widget.encounterId));
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.prescribeDone)));
                              }
                            }
                          },
                          icon: const Icon(Icons.receipt_long_outlined),
                          label: Text(l.prescribeAction),
                        )
                      : null,
                ),
                EncounterPrescriptions(encounterId: widget.encounterId, asProvider: true),
              ],
              if (nursing) ...[
                SectionHeader(
                  l.proceduresSection,
                  trailing: open
                      ? TextButton.icon(
                          onPressed: () async {
                            final done = await Navigator.of(context).push<bool>(MaterialPageRoute(
                              builder: (_) => RecordProcedureScreen(encounterId: widget.encounterId),
                            ));
                            if (done == true) _reload();
                          },
                          icon: const Icon(Icons.healing_outlined),
                          label: Text(l.procedureRecord),
                        )
                      : null,
                ),
                if (b.procedures.isEmpty)
                  Text(l.proceduresEmpty)
                else
                  for (final p in b.procedures)
                    SoftCard(
                      margin: const EdgeInsets.only(bottom: AfyaSpacing.s),
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        title: Text(p.procedureCode),
                        subtitle: Text(p.note.isEmpty ? p.outcome.label(l) : '${p.outcome.label(l)}\n${p.note}'),
                        isThreeLine: p.note.isNotEmpty,
                      ),
                    ),
              ],
              if (!nursing && _canPrescribe) ...[
                SectionHeader(l.dxReferrals),
                CardTile(
                  leading: const CircleIcon(Icons.science_outlined, size: 44, background: Colors.white),
                  title: l.dxReferralsOpen,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ReferralsScreen(encounterId: widget.encounterId, open: open),
                    ),
                  ),
                ),
              ],
              SectionHeader(l.fuPlanSection),
              CardTile(
                leading: const CircleIcon(Icons.event_repeat, size: 44, background: Colors.white),
                title: l.fuPlanOpen,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => CareEpisodeScreen(encounterId: widget.encounterId)),
                ),
              ),
              if (open) ...[
                const SizedBox(height: AfyaSpacing.l),
                BusyButton(label: l.completeConsultation, busy: _busy, onPressed: _complete),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _RecordSheet extends ConsumerStatefulWidget {
  const _RecordSheet({required this.encounterId, this.amends});

  final String encounterId;
  final ClinicalRecord? amends;

  @override
  ConsumerState<_RecordSheet> createState() => _RecordSheetState();
}

class _RecordSheetState extends ConsumerState<_RecordSheet> {
  final _body = TextEditingController();
  final _keys = IdempotencyKeys();
  ClinicalRecordType _type = ClinicalRecordType.note;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _type = widget.amends?.type ?? ClinicalRecordType.note;
  }

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final text = _body.text.trim();
    if (text.isEmpty || text.length > 4000) {
      setState(() => _error = l.recordBodyInvalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final key = _keys.forRequest('${_type.wire}|${widget.amends?.id ?? ''}|$text');
      await ref.read(encounterRepositoryProvider).addRecord(
            encounterId: widget.encounterId,
            type: _type,
            body: text,
            idempotencyKey: key,
            amendsRecordId: widget.amends?.id,
          );
      _keys.reset();
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = failureMessage(l, e, conflict: l.recordConflict, ruleViolation: l.recordRule);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AfyaSpacing.screen,
          0,
          AfyaSpacing.screen,
          AfyaSpacing.screen + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(widget.amends == null ? l.recordWrite : l.recordAmend, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: AfyaSpacing.s),
              Text(l.recordSignedWarning, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: AfyaSpacing.m),
              ChoiceField<ClinicalRecordType>(
                label: l.fieldRecordType,
                value: _type,
                items: const [
                  ClinicalRecordType.note,
                  ClinicalRecordType.assessment,
                  ClinicalRecordType.advice,
                  ClinicalRecordType.referral,
                  ClinicalRecordType.followUp,
                ],
                labelOf: (t) => t.label(l),
                onChanged: (t) => setState(() => _type = t),
              ),
              const SizedBox(height: AfyaSpacing.m),
              TextField(
                controller: _body,
                minLines: 4,
                maxLines: 10,
                maxLength: 4000,
                decoration: InputDecoration(labelText: l.fieldRecordBody),
              ),
              if (_error != null) ...[const SizedBox(height: AfyaSpacing.s), InlineMessage(_error!)],
              const SizedBox(height: AfyaSpacing.m),
              BusyButton(label: l.recordSign, busy: _busy, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}
