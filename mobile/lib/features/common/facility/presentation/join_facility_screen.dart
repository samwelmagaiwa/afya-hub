import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/facility_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/services/validators.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/form_widgets.dart';
import 'facility_lists_screens.dart';

/// A professional looks for a verified facility and asks to work there. The search shows a public summary only (no
/// licences, coordinates or identifiers). Slots can be published only at a facility where the request was approved.
class JoinFacilityScreen extends ConsumerStatefulWidget {
  const JoinFacilityScreen({super.key});

  @override
  ConsumerState<JoinFacilityScreen> createState() => _JoinFacilityScreenState();
}

class _JoinFacilityScreenState extends ConsumerState<JoinFacilityScreen> {
  final _query = TextEditingController();
  List<FacilitySummary>? _results;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final l = AppLocalizations.of(context);
    final q = _query.text.trim();
    if (q.length < 3 || q.length > 60) {
      setState(() => _error = l.fmJoinShort);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final found = await ref.read(facilityRepositoryProvider).search(q);
      if (mounted) setState(() => _results = found);
    } catch (e) {
      if (mounted) setState(() => _error = failureMessage(l, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.fmJoinTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          TextField(
            controller: _query,
            maxLength: 60,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(),
            decoration: InputDecoration(
              labelText: l.fmJoinSearch,
              counterText: '',
              suffixIcon: IconButton(
                tooltip: l.fmJoinSearchAction,
                onPressed: _busy ? null : _search,
                icon: const Icon(Icons.search),
              ),
            ),
          ),
          if (_error != null) ...[const SizedBox(height: AfyaSpacing.s), InlineMessage(_error!)],
          const SizedBox(height: AfyaSpacing.m),
          if (_busy) const LinearProgressIndicator(),
          if (_results != null && _results!.isEmpty) Text(l.fmJoinNone),
          for (final f in _results ?? const <FacilitySummary>[])
            CardTile(
              leading: const Icon(Icons.local_hospital_outlined),
              title: f.displayName,
              subtitle: '${f.facilityType.label(l)} · ${f.addressText}',
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(
                context,
              ).push(MaterialPageRoute<void>(builder: (_) => AffiliationRequestScreen(facility: f))),
            ),
        ],
      ),
    );
  }
}

/// The request itself: role, department, how and since when the person works there. The professional is never
/// named in the request: the server knows who is signed in.
class AffiliationRequestScreen extends ConsumerStatefulWidget {
  const AffiliationRequestScreen({super.key, required this.facility});

  final FacilitySummary facility;

  @override
  ConsumerState<AffiliationRequestScreen> createState() => _AffiliationRequestScreenState();
}

class _AffiliationRequestScreenState extends ConsumerState<AffiliationRequestScreen> {
  final _role = TextEditingController();
  final _department = TextEditingController();
  WorkArrangement _arrangement = WorkArrangement.employee;
  DateTime? _start;
  DateTime? _end;
  bool _current = true;
  bool _busy = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _role.dispose();
    _department.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    final role = _role.text.trim();
    final department = _department.text.trim();
    final today = DateTime.now();
    final valid =
        Validators.lengthBetween(role, 2, 60) &&
        (department.isEmpty || Validators.lengthBetween(department, 1, 60)) &&
        _start != null &&
        (_current || (_end != null && !_end!.isBefore(_start!) && !_end!.isAfter(today)));
    if (!valid) {
      setState(() => _error = l.errInvalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(facilityRepositoryProvider)
          .requestAffiliation(
            widget.facility.id,
            roleAtFacility: role,
            department: department,
            startDate: Fmt.apiDate(_start!),
            workArrangement: _arrangement,
            current: _current,
            endDate: _current ? null : Fmt.apiDate(_end!),
          );
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = failureMessage(
            l,
            e,
            conflict: l.fmJoinConflict,
            ruleViolation: l.fmJoinRule,
            notFound: l.fmJoinNotFound,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final now = DateTime.now();
    return Scaffold(
      appBar: AppBar(title: Text(l.fmJoinFormTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          GradientHeaderCard(
            leading: const CircleIcon(Icons.local_hospital_outlined, size: 44, background: Colors.white),
            title: widget.facility.displayName,
            subtitle: widget.facility.facilityType.label(l),
          ),
          const SizedBox(height: AfyaSpacing.m),
          if (_sent)
            InlineMessage(l.fmJoinDone, tone: Tone.success)
          else ...[
            TextField(
              controller: _role,
              maxLength: 60,
              enabled: !_busy,
              decoration: InputDecoration(labelText: l.fmJoinRole, counterText: ''),
            ),
            const SizedBox(height: AfyaSpacing.s),
            TextField(
              controller: _department,
              maxLength: 60,
              enabled: !_busy,
              decoration: InputDecoration(labelText: l.fmJoinDepartment, counterText: ''),
            ),
            const SizedBox(height: AfyaSpacing.s),
            ChoiceField<WorkArrangement>(
              label: l.fmJoinArrangement,
              value: _arrangement,
              items: WorkArrangement.sendable,
              labelOf: (w) => w.label(l),
              onChanged: (w) => setState(() => _arrangement = w),
            ),
            const SizedBox(height: AfyaSpacing.s),
            DateField(
              label: l.fmJoinStart,
              value: _start,
              firstDate: DateTime(now.year - 60, now.month, now.day),
              lastDate: DateTime(now.year + 1, now.month, now.day),
              initialDate: now,
              onChanged: (d) => setState(() => _start = d),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _current,
              onChanged: _busy ? null : (v) => setState(() => _current = v),
              title: Text(l.fmJoinCurrent),
            ),
            if (!_current)
              DateField(
                label: l.fmJoinEnd,
                value: _end,
                firstDate: _start ?? DateTime(now.year - 60),
                lastDate: now,
                initialDate: now,
                onChanged: (d) => setState(() => _end = d),
              ),
            if (_error != null) ...[const SizedBox(height: AfyaSpacing.s), InlineMessage(_error!)],
            const SizedBox(height: AfyaSpacing.l),
            BusyButton(label: l.fmJoinSubmit, busy: _busy, onPressed: _submit),
          ],
        ],
      ),
    );
  }
}
