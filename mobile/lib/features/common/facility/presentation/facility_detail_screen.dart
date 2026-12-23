import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/facility_models.dart';
import '../../../../shared/models/registration_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/services/validators.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/form_widgets.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../registration/presentation/my_facilities_screen.dart';
import '../../../provider/appointments/presentation/facility_checkin_screen.dart';
import 'facility_lists_screens.dart';

/// One facility, loaded when the screen opens and dropped when it closes.
final facilityProvider = FutureProvider.autoDispose.family<Facility, String>(
  (ref, id) => ref.watch(facilityRepositoryProvider).get(id),
);

extension FacilityRoleLabel on String {
  /// `OWNER`, `ADMIN` or `STAFF` as a person-readable word; anything else is shown as it is.
  String roleLabel(AppLocalizations l) => switch (this) {
    'OWNER' => l.fmRoleOwner,
    'ADMIN' => l.fmRoleAdmin,
    'STAFF' => l.fmRoleStaff,
    _ => this,
  };
}

extension LicenceLabel on Licence {
  String label(AppLocalizations l) {
    if (status == LicenceStatus.verified && !valid) return l.fmLicenceExpired;
    return switch (status) {
      LicenceStatus.submitted || LicenceStatus.unknown => l.fmLicenceSubmitted,
      LicenceStatus.verified => l.fmLicenceVerified,
      LicenceStatus.rejected => l.fmLicenceRejected,
    };
  }

  Tone get tone {
    if (status == LicenceStatus.verified) return valid ? Tone.success : Tone.danger;
    return status == LicenceStatus.rejected ? Tone.danger : Tone.warning;
  }
}

/// A facility the person belongs to (design 20/21 style cards on the blue palette): who it is, whether it can take
/// bookings, its hours and licences, and the places to manage it. Owners and administrators see the management
/// actions; the server checks the role again on every call.
class FacilityDetailScreen extends ConsumerWidget {
  const FacilityDetailScreen({super.key, required this.facilityId});

  final String facilityId;

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  Future<void> _edit(BuildContext context, WidgetRef ref, Facility f) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _EditSheet(facility: f),
    );
    if (saved == true) {
      ref.invalidate(facilityProvider(facilityId));
      ref.invalidate(myFacilitiesProvider);
    }
  }

  Future<void> _addLicence(BuildContext context, WidgetRef ref, Facility f) async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _LicenceSheet(facilityId: f.id),
    );
    if (added == true) ref.invalidate(facilityProvider(facilityId));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(facilityProvider(facilityId));
    return Scaffold(
      appBar: AppBar(title: Text(l.facilityDetailTitle)),
      body: AsyncBody<Facility>(
        value: value,
        onRetry: () => ref.invalidate(facilityProvider(facilityId)),
        data: (f) => RefreshIndicator(
          onRefresh: () async => ref.refresh(facilityProvider(facilityId).future),
          child: ListView(
            padding: const EdgeInsets.all(AfyaSpacing.screen),
            children: [
              GradientHeaderCard(
                leading: const CircleIcon(Icons.local_hospital_outlined, size: 44, background: Colors.white),
                title: f.displayName,
                subtitle: f.facilityType.label(l),
                trailing: StatusChip(label: f.status.label(l), tone: f.status.tone),
              ),
              const SizedBox(height: AfyaSpacing.s + 4),
              InlineMessage(
                f.operational ? l.fmOperational : l.fmNotOperational,
                tone: f.operational ? Tone.success : Tone.warning,
              ),
              SectionHeader(
                l.fmDetailsSection,
                trailing: f.isAdmin && f.status != FacilityStatus.rejected
                    ? TextButton.icon(
                        onPressed: () => _edit(context, ref, f),
                        icon: const Icon(Icons.edit_outlined),
                        label: Text(l.fmEdit),
                      )
                    : null,
              ),
              SoftCard(
                child: Column(
                  children: [
                    DetailRow(icon: Icons.apartment_outlined, label: l.fmLegalName, value: f.legalName),
                    if (f.tradingName != null && f.tradingName!.isNotEmpty)
                      DetailRow(icon: Icons.storefront_outlined, label: l.fmTradingName, value: f.tradingName!),
                    if (f.hfrIdentifier != null && f.hfrIdentifier!.isNotEmpty)
                      DetailRow(icon: Icons.tag, label: l.fmHfr, value: f.hfrIdentifier!),
                    DetailRow(icon: Icons.place_outlined, label: l.fmAddress, value: f.addressText),
                    DetailRow(icon: Icons.public, label: l.fmJurisdiction, value: f.jurisdiction.label(l)),
                    if (f.myRole != null)
                      DetailRow(icon: Icons.badge_outlined, label: l.fmYourRole, value: f.myRole!.roleLabel(l)),
                  ],
                ),
              ),
              SectionHeader(l.fmHoursSection),
              _Hours(hours: f.operatingHours),
              SectionHeader(
                l.fmLicencesSection,
                trailing: f.isAdmin
                    ? TextButton.icon(
                        onPressed: () => _addLicence(context, ref, f),
                        icon: const Icon(Icons.add),
                        label: Text(l.fmLicenceAdd),
                      )
                    : null,
              ),
              if (f.licences.isEmpty)
                Text(l.fmLicenceNone)
              else
                for (final lic in f.licences)
                  CardTile(
                    leading: const Icon(Icons.verified_outlined),
                    title: '${lic.licenceType} · ${lic.licenceNumber}',
                    subtitle: '${lic.authority}\n${l.fmLicenceValidTo(Fmt.dateString(context, lic.validTo))}',
                    trailing: StatusChip(label: lic.label(l), tone: lic.tone),
                  ),
              SectionHeader(l.fmManageSection),
              if (f.status == FacilityStatus.verified && f.canCheckIn)
                CardTile(
                  leading: const Icon(Icons.how_to_reg),
                  title: l.checkInTitle,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _open(context, FacilityCheckInScreen(facility: f)),
                ),
              CardTile(
                leading: const Icon(Icons.medical_services_outlined),
                title: l.fmServicesTitle,
                subtitle: l.fmServicesHint,
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(context, FacilityServicesScreen(facility: f)),
              ),
              CardTile(
                leading: const Icon(Icons.account_tree_outlined),
                title: l.fmBranchesTitle,
                subtitle: l.fmBranchesHint,
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(context, FacilityBranchesScreen(facility: f)),
              ),
              if (f.isAdmin) ...[
                CardTile(
                  leading: const Icon(Icons.how_to_reg_outlined),
                  title: l.fmStaffTitle,
                  subtitle: l.fmStaffHint,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _open(context, AffiliationRequestsScreen(facility: f)),
                ),
                CardTile(
                  leading: const Icon(Icons.history),
                  title: l.fmHistoryTitle,
                  subtitle: l.fmHistoryHint,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _open(context, FacilityHistoryScreen(facilityId: f.id)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Hours extends StatelessWidget {
  const _Hours({required this.hours});

  final List<OperatingHours> hours;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (hours.isEmpty) return Text(l.fmHoursNone);
    final byDay = {for (final h in hours) h.weekday: h};
    final locale = Localizations.localeOf(context).toString();
    return SoftCard(
      child: Column(
        children: [
          for (var d = 1; d <= 7; d++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(child: Text(weekdayName(d, locale))),
                  Text(
                    byDay[d] == null ? l.fmClosed : '${byDay[d]!.opens} – ${byDay[d]!.closes}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: byDay[d] == null ? AfyaColors.inkHint : null,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The full name of a weekday where 1 is Monday and 7 is Sunday, in the app's language.
String weekdayName(int weekday, String locale) =>
    DateFormat.EEEE(locale).format(DateTime.utc(2024, 1, weekday)); // 1 January 2024 was a Monday

/// Trading name and opening hours. Only what changed is sent: a name left as it was is not sent, and the hours are
/// sent as the whole list (an empty list clears them).
class _EditSheet extends ConsumerStatefulWidget {
  const _EditSheet({required this.facility});

  final Facility facility;

  @override
  ConsumerState<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends ConsumerState<_EditSheet> {
  late final TextEditingController _name = TextEditingController(text: widget.facility.tradingName ?? '');
  late final Map<int, (TimeOfDay, TimeOfDay)?> _days = {for (var d = 1; d <= 7; d++) d: _initial(d)};
  bool _busy = false;
  String? _error;

  (TimeOfDay, TimeOfDay)? _initial(int day) {
    final h = widget.facility.operatingHours.where((e) => e.weekday == day).firstOrNull;
    return h == null ? null : (_parse(h.opens), _parse(h.closes));
  }

  static TimeOfDay _parse(String hhmm) {
    final p = hhmm.split(':');
    return TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
  }

  static String _fmt(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  static int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pick(int day, {required bool opens}) async {
    final current = _days[day]!;
    final picked = await showTimePicker(context: context, initialTime: opens ? current.$1 : current.$2);
    if (picked == null) return;
    setState(() => _days[day] = opens ? (picked, current.$2) : (current.$1, picked));
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final name = _name.text.trim();
    if (name.length > 160) {
      setState(() => _error = l.invalidLength);
      return;
    }
    for (final e in _days.entries) {
      final v = e.value;
      if (v != null && _minutes(v.$2) <= _minutes(v.$1)) {
        setState(() => _error = l.fmHoursOrder);
        return;
      }
    }
    final hours = [
      for (final e in _days.entries)
        if (e.value != null) OperatingHours(weekday: e.key, opens: _fmt(e.value!.$1), closes: _fmt(e.value!.$2)),
    ];
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(facilityRepositoryProvider)
          .updateProfile(
            widget.facility.id,
            tradingName: name == (widget.facility.tradingName ?? '') ? null : name,
            operatingHours: hours,
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = failureMessage(l, e, ruleViolation: l.fmRule, conflict: l.fmRule));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AfyaSpacing.screen,
        0,
        AfyaSpacing.screen,
        MediaQuery.of(context).viewInsets.bottom + AfyaSpacing.screen,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.fmEditTitle, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AfyaSpacing.xs),
            Text(l.fmEditHint, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: AfyaSpacing.m),
            TextField(
              controller: _name,
              enabled: !_busy,
              maxLength: 160,
              decoration: InputDecoration(labelText: l.fmTradingName, counterText: ''),
            ),
            const SizedBox(height: AfyaSpacing.s),
            Text(l.fmHoursSection, style: Theme.of(context).textTheme.titleSmall),
            for (var d = 1; d <= 7; d++)
              Row(
                children: [
                  Switch(
                    value: _days[d] != null,
                    onChanged: _busy
                        ? null
                        : (on) => setState(
                            () => _days[d] = on
                                ? (const TimeOfDay(hour: 8, minute: 0), const TimeOfDay(hour: 17, minute: 0))
                                : null,
                          ),
                  ),
                  Expanded(child: Text(weekdayName(d, locale))),
                  if (_days[d] != null) ...[
                    TextButton(onPressed: _busy ? null : () => _pick(d, opens: true), child: Text(_fmt(_days[d]!.$1))),
                    const Text('–'),
                    TextButton(onPressed: _busy ? null : () => _pick(d, opens: false), child: Text(_fmt(_days[d]!.$2))),
                  ] else
                    Text(l.fmClosed, style: const TextStyle(color: AfyaColors.inkHint)),
                ],
              ),
            if (_error != null) ...[const SizedBox(height: AfyaSpacing.s), InlineMessage(_error!)],
            const SizedBox(height: AfyaSpacing.m),
            BusyButton(label: l.save, busy: _busy, onPressed: _save),
          ],
        ),
      ),
    );
  }
}

class _LicenceSheet extends ConsumerStatefulWidget {
  const _LicenceSheet({required this.facilityId});

  final String facilityId;

  @override
  ConsumerState<_LicenceSheet> createState() => _LicenceSheetState();
}

class _LicenceSheetState extends ConsumerState<_LicenceSheet> {
  final _authority = TextEditingController();
  final _type = TextEditingController();
  final _number = TextEditingController();
  DateTime? _validTo;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _authority.dispose();
    _type.dispose();
    _number.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final texts = [_authority.text.trim(), _type.text.trim(), _number.text.trim()];
    if (texts.any((t) => !Validators.lengthBetween(t, 2, 60)) ||
        _validTo == null ||
        !_validTo!.isAfter(DateTime.now())) {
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
          .addLicence(
            widget.facilityId,
            authority: texts[0],
            licenceType: texts[1],
            licenceNumber: texts[2],
            validTo: Fmt.apiDate(_validTo!),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.fmLicenceDone)));
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = failureMessage(l, e, conflict: l.fmLicenceConflict));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final now = DateTime.now();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AfyaSpacing.screen,
        0,
        AfyaSpacing.screen,
        MediaQuery.of(context).viewInsets.bottom + AfyaSpacing.screen,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.fmLicenceAdd, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AfyaSpacing.xs),
            Text(l.fmLicenceIntro, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: AfyaSpacing.m),
            TextField(
              controller: _authority,
              enabled: !_busy,
              maxLength: 60,
              decoration: InputDecoration(labelText: l.fmLicenceAuthority, counterText: ''),
            ),
            const SizedBox(height: AfyaSpacing.s),
            TextField(
              controller: _type,
              enabled: !_busy,
              maxLength: 60,
              decoration: InputDecoration(labelText: l.fmLicenceType, counterText: ''),
            ),
            const SizedBox(height: AfyaSpacing.s),
            TextField(
              controller: _number,
              enabled: !_busy,
              maxLength: 60,
              decoration: InputDecoration(labelText: l.fmLicenceNumber, counterText: ''),
            ),
            const SizedBox(height: AfyaSpacing.s),
            DateField(
              label: l.fmLicenceEnd,
              value: _validTo,
              firstDate: now.add(const Duration(days: 1)),
              lastDate: DateTime(now.year + 30),
              initialDate: now.add(const Duration(days: 365)),
              onChanged: (d) => setState(() => _validTo = d),
            ),
            if (_error != null) ...[const SizedBox(height: AfyaSpacing.s), InlineMessage(_error!)],
            const SizedBox(height: AfyaSpacing.m),
            BusyButton(label: l.save, busy: _busy, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
