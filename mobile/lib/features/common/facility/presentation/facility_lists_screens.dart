import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
import '../../../../shared/widgets/state_views.dart';

extension WorkArrangementLabel on WorkArrangement {
  String label(AppLocalizations l) => switch (this) {
    WorkArrangement.employee || WorkArrangement.unknown => l.fmWorkEmployee,
    WorkArrangement.contractor => l.fmWorkContractor,
    WorkArrangement.visiting => l.fmWorkVisiting,
    WorkArrangement.locum => l.fmWorkLocum,
  };
}

extension AffiliationStatusLabel on AffiliationStatus {
  String label(AppLocalizations l) => switch (this) {
    AffiliationStatus.pending || AffiliationStatus.unknown => l.fmArrPending,
    AffiliationStatus.approved => l.fmArrApproved,
    AffiliationStatus.rejected => l.fmArrRejected,
    AffiliationStatus.ended => l.fmArrEnded,
  };

  Tone get tone => switch (this) {
    AffiliationStatus.approved => Tone.success,
    AffiliationStatus.rejected => Tone.danger,
    AffiliationStatus.ended => Tone.neutral,
    AffiliationStatus.pending || AffiliationStatus.unknown => Tone.warning,
  };
}

// Services ---------------------------------------------------------------------------------------------------

final _servicesProvider = FutureProvider.autoDispose.family<List<ServiceOffer>, String>(
  (ref, id) => ref.watch(facilityRepositoryProvider).services(id),
);

/// What the facility says it offers: for each of the six service families, the ways it is delivered. It is the
/// facility's own claim and is shown that way. Owners and administrators can change it; the server refuses a family
/// that does not fit the facility type (`422`).
class FacilityServicesScreen extends ConsumerStatefulWidget {
  const FacilityServicesScreen({super.key, required this.facility});

  final Facility facility;

  @override
  ConsumerState<FacilityServicesScreen> createState() => _FacilityServicesScreenState();
}

class _FacilityServicesScreenState extends ConsumerState<FacilityServicesScreen> {
  Map<ServiceFamily, Set<ServiceMode>>? _chosen;
  bool _busy = false;
  String? _error;

  static final _families = [
    for (final f in ServiceFamily.values)
      if (f != ServiceFamily.unknown) f,
  ];
  static final _modes = [
    for (final m in ServiceMode.values)
      if (m != ServiceMode.unknown) m,
  ];

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final offers = [
      for (final e in _chosen!.entries)
        if (e.value.isNotEmpty)
          ServiceOffer(
            family: e.key,
            modes: [
              for (final m in _modes)
                if (e.value.contains(m)) m,
            ],
          ),
    ];
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(facilityRepositoryProvider).replaceServices(widget.facility.id, offers);
      ref.invalidate(_servicesProvider(widget.facility.id));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.fmSaved)));
    } catch (e) {
      if (mounted) {
        setState(() => _error = failureMessage(l, e, ruleViolation: l.fmServicesRule, conflict: l.fmServicesRule));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(_servicesProvider(widget.facility.id));
    final admin = widget.facility.isAdmin;
    return Scaffold(
      appBar: AppBar(title: Text(l.fmServicesTitle)),
      body: AsyncBody<List<ServiceOffer>>(
        value: value,
        onRetry: () => ref.invalidate(_servicesProvider(widget.facility.id)),
        data: (offers) {
          _chosen ??= {
            for (final f in _families) f: {...offers.where((o) => o.family == f).expand((o) => o.modes)},
          };
          return ListView(
            padding: const EdgeInsets.all(AfyaSpacing.screen),
            children: [
              InlineMessage(l.fmServicesIntro, tone: Tone.info),
              const SizedBox(height: AfyaSpacing.m),
              for (final f in _families)
                Padding(
                  padding: const EdgeInsets.only(bottom: AfyaSpacing.s + 4),
                  child: SoftCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          f.label(l),
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: AfyaSpacing.s),
                        Wrap(
                          spacing: AfyaSpacing.s,
                          children: [
                            for (final m in _modes)
                              FilterChip(
                                label: Text(m.label(l)),
                                labelStyle: TextStyle(
                                  color: _chosen![f]!.contains(m) ? Colors.white : AfyaColors.ink,
                                  fontWeight: FontWeight.w700,
                                ),
                                checkmarkColor: Colors.white,
                                selected: _chosen![f]!.contains(m),
                                onSelected: admin && !_busy
                                    ? (on) => setState(() => on ? _chosen![f]!.add(m) : _chosen![f]!.remove(m))
                                    : null,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              if (_error != null) ...[InlineMessage(_error!), const SizedBox(height: AfyaSpacing.s)],
              if (admin) BusyButton(label: l.fmServicesSave, busy: _busy, onPressed: _save),
            ],
          );
        },
      ),
    );
  }
}

// Branches ---------------------------------------------------------------------------------------------------

final _branchesProvider = FutureProvider.autoDispose.family<List<Branch>, String>(
  (ref, id) => ref.watch(facilityRepositoryProvider).branches(id),
);

class FacilityBranchesScreen extends ConsumerWidget {
  const FacilityBranchesScreen({super.key, required this.facility});

  final Facility facility;

  Future<void> _close(BuildContext context, WidgetRef ref, Branch b) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.fmBranchCloseTitle),
        content: Text(l.fmBranchCloseBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.back)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.fmBranchCloseYes)),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(facilityRepositoryProvider).closeBranch(facility.id, b.id);
      ref.invalidate(_branchesProvider(facility.id));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(failureMessage(l, e))));
    }
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _BranchSheet(facilityId: facility.id),
    );
    if (added == true) ref.invalidate(_branchesProvider(facility.id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(_branchesProvider(facility.id));
    return Scaffold(
      appBar: AppBar(title: Text(l.fmBranchesTitle)),
      floatingActionButton: facility.isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _add(context, ref),
              icon: const Icon(Icons.add),
              label: Text(l.fmBranchAdd),
            )
          : null,
      body: AsyncBody<List<Branch>>(
        value: value,
        onRetry: () => ref.invalidate(_branchesProvider(facility.id)),
        data: (items) {
          if (items.isEmpty) {
            return EmptyView(icon: Icons.account_tree_outlined, title: l.fmBranchesEmpty, message: l.fmBranchesHint);
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(AfyaSpacing.screen, AfyaSpacing.screen, AfyaSpacing.screen, 96),
            children: [
              for (final b in items)
                CardTile(
                  leading: const Icon(Icons.account_tree_outlined),
                  title: b.name,
                  subtitle: b.addressText,
                  trailing: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      StatusChip(
                        label: b.status == BranchStatus.closed ? l.fmBranchClosed : l.fmBranchActive,
                        tone: b.status == BranchStatus.closed ? Tone.neutral : Tone.success,
                      ),
                      if (facility.isAdmin && b.status == BranchStatus.active)
                        TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: Size.zero,
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () => _close(context, ref, b),
                          child: Text(l.fmBranchCloseYes),
                        ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _BranchSheet extends ConsumerStatefulWidget {
  const _BranchSheet({required this.facilityId});

  final String facilityId;

  @override
  ConsumerState<_BranchSheet> createState() => _BranchSheetState();
}

class _BranchSheetState extends ConsumerState<_BranchSheet> {
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _lat = TextEditingController();
  final _lon = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _address, _lat, _lon]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _num(TextEditingController c) => double.tryParse(c.text.trim().replaceAll(',', '.'));

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final name = _name.text.trim();
    final address = _address.text.trim();
    final lat = _num(_lat);
    final lon = _num(_lon);
    if (!Validators.lengthBetween(name, 2, 120) || !Validators.lengthBetween(address, 5, 240)) {
      setState(() => _error = l.errInvalid);
      return;
    }
    if (lat == null || lon == null || !Validators.inTanzania(lat, lon)) {
      setState(() => _error = l.fmBranchPlace);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(facilityRepositoryProvider)
          .addBranch(widget.facilityId, name: name, addressText: address, latitude: lat, longitude: lon);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.fmBranchDone)));
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = failureMessage(l, e, conflict: l.fmBranchConflict));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    const numeric = TextInputType.numberWithOptions(decimal: true, signed: true);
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
            Text(l.fmBranchAdd, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AfyaSpacing.m),
            TextField(
              controller: _name,
              enabled: !_busy,
              maxLength: 120,
              decoration: InputDecoration(labelText: l.fmBranchName, counterText: ''),
            ),
            const SizedBox(height: AfyaSpacing.s),
            TextField(
              controller: _address,
              enabled: !_busy,
              maxLength: 240,
              decoration: InputDecoration(labelText: l.fmBranchAddress, counterText: ''),
            ),
            const SizedBox(height: AfyaSpacing.s),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _lat,
                    enabled: !_busy,
                    keyboardType: numeric,
                    decoration: InputDecoration(labelText: l.fieldLatitude),
                  ),
                ),
                const SizedBox(width: AfyaSpacing.s),
                Expanded(
                  child: TextField(
                    controller: _lon,
                    enabled: !_busy,
                    keyboardType: numeric,
                    decoration: InputDecoration(labelText: l.fieldLongitude),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AfyaSpacing.xs),
            Text(l.fmBranchPlace, style: Theme.of(context).textTheme.bodySmall),
            if (_error != null) ...[const SizedBox(height: AfyaSpacing.s), InlineMessage(_error!)],
            const SizedBox(height: AfyaSpacing.m),
            BusyButton(label: l.save, busy: _busy, onPressed: _save),
          ],
        ),
      ),
    );
  }
}

// Staff requests ---------------------------------------------------------------------------------------------

final _affiliationsProvider = FutureProvider.autoDispose.family<List<Affiliation>, String>(
  (ref, id) => ref.watch(facilityRepositoryProvider).affiliations(id),
);

/// Requests from professionals to work at the facility, for owners and administrators. The server names no person
/// in these requests, so each shows the role asked for, the department, the arrangement and the dates. It refuses
/// approving your own request (`403`) and a decision on one that was already decided (`409`).
class AffiliationRequestsScreen extends ConsumerStatefulWidget {
  const AffiliationRequestsScreen({super.key, required this.facility});

  final Facility facility;

  @override
  ConsumerState<AffiliationRequestsScreen> createState() => _AffiliationRequestsScreenState();
}

class _AffiliationRequestsScreenState extends ConsumerState<AffiliationRequestsScreen> {
  String? _busyId;

  Future<void> _decide(Affiliation a, {required bool approve}) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (!approve) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l.fmStaffRejectTitle),
          content: Text(l.fmStaffRejectBody),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.back)),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.fmStaffReject)),
          ],
        ),
      );
      if (ok != true) return;
    }
    setState(() => _busyId = a.id);
    try {
      await ref.read(facilityRepositoryProvider).decide(widget.facility.id, a.id, approve: approve);
      ref.invalidate(_affiliationsProvider(widget.facility.id));
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(failureMessage(l, e, conflict: l.fmStaffConflict, ruleViolation: l.fmStaffConflict)),
        ),
      );
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(_affiliationsProvider(widget.facility.id));
    return Scaffold(
      appBar: AppBar(title: Text(l.fmStaffTitle)),
      body: AsyncBody<List<Affiliation>>(
        value: value,
        onRetry: () => ref.invalidate(_affiliationsProvider(widget.facility.id)),
        data: (items) {
          if (items.isEmpty) {
            return EmptyView(icon: Icons.how_to_reg_outlined, title: l.fmStaffEmptyTitle, message: l.fmStaffEmptyBody);
          }
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(_affiliationsProvider(widget.facility.id).future),
            child: ListView(
              padding: const EdgeInsets.all(AfyaSpacing.screen),
              children: [
                for (final a in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AfyaSpacing.s + 4),
                    child: SoftCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const CircleIcon(Icons.badge_outlined, size: 44, background: Colors.white),
                              const SizedBox(width: AfyaSpacing.m - 4),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Plain text from the server, never markup.
                                    Text(
                                      a.roleAtFacility,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                                    ),
                                    if (a.department != null && a.department!.isNotEmpty) Text(a.department!),
                                    Text(
                                      a.workArrangement.label(l),
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft),
                                    ),
                                  ],
                                ),
                              ),
                              StatusChip(label: a.status.label(l), tone: a.status.tone),
                            ],
                          ),
                          const SizedBox(height: AfyaSpacing.s),
                          Text(
                            a.endDate == null
                                ? l.fmStaffSince(Fmt.dateString(context, a.startDate))
                                : l.fmStaffSinceUntil(
                                    Fmt.dateString(context, a.startDate),
                                    Fmt.dateString(context, a.endDate!),
                                  ),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          Text(
                            l.fmStaffRequested(Fmt.day(context, a.requestedAt)),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          if (a.status == AffiliationStatus.pending) ...[
                            const SizedBox(height: AfyaSpacing.s + 2),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: _busyId == null ? () => _decide(a, approve: false) : null,
                                    child: Text(l.fmStaffReject),
                                  ),
                                ),
                                const SizedBox(width: AfyaSpacing.s),
                                Expanded(
                                  child: FilledButton(
                                    onPressed: _busyId == null ? () => _decide(a, approve: true) : null,
                                    child: _busyId == a.id
                                        ? const SizedBox(
                                            height: 18,
                                            width: 18,
                                            child: CircularProgressIndicator(strokeWidth: 2),
                                          )
                                        : Text(l.fmStaffApprove),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// History ----------------------------------------------------------------------------------------------------

final _changesProvider = FutureProvider.autoDispose.family<List<FacilityChange>, String>(
  (ref, id) => ref.watch(facilityRepositoryProvider).changes(id),
);

class FacilityHistoryScreen extends ConsumerWidget {
  const FacilityHistoryScreen({super.key, required this.facilityId});

  final String facilityId;

  static String _field(AppLocalizations l, String field) => switch (field) {
    'ADDRESS' => l.fmFieldAddress,
    'LOCATION' => l.fmFieldLocation,
    'TRADING_NAME' => l.fmFieldTradingName,
    'OPERATING_HOURS' => l.fmFieldHours,
    'LICENCE_ADDED' => l.fmFieldLicenceAdded,
    'BRANCH_ADDED' => l.fmFieldBranchAdded,
    'BRANCH_CLOSED' => l.fmFieldBranchClosed,
    _ => field,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(_changesProvider(facilityId));
    return Scaffold(
      appBar: AppBar(title: Text(l.fmHistoryTitle)),
      body: AsyncBody<List<FacilityChange>>(
        value: value,
        onRetry: () => ref.invalidate(_changesProvider(facilityId)),
        data: (items) {
          if (items.isEmpty) {
            return EmptyView(icon: Icons.history, title: l.fmHistoryEmpty, message: l.fmHistoryHint);
          }
          return ListView(
            padding: const EdgeInsets.all(AfyaSpacing.screen),
            children: [
              for (final c in items)
                CardTile(
                  leading: const Icon(Icons.history),
                  title: _field(l, c.field),
                  subtitle: [
                    Fmt.dayAndTime(context, c.changedAt),
                    if (c.oldValue != null || c.newValue != null) '${c.oldValue ?? '–'} → ${c.newValue ?? '–'}',
                  ].join('\n'),
                ),
            ],
          );
        },
      ),
    );
  }
}
