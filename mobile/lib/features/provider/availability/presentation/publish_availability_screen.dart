import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/constants/east_africa_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/registration_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../common/registration/presentation/my_facilities_screen.dart';

/// The limits the API enforces. They are checked here only to tell the person early; the server checks them again.
const _minLeadMinutes = 30;
const _maxAheadDays = 60;
const _maxSlotsPerWindow = 60;
const _slotChoices = [10, 15, 20, 30, 45, 60, 90, 120];

/// Cut a window of time into equal bookable slots at a facility (`POST /professionals/me/availability`). The
/// professional is the signed-in user; the screen sends no professional id.
class PublishAvailabilityScreen extends ConsumerStatefulWidget {
  const PublishAvailabilityScreen({super.key});

  @override
  ConsumerState<PublishAvailabilityScreen> createState() => _PublishAvailabilityScreenState();
}

class _PublishAvailabilityScreenState extends ConsumerState<PublishAvailabilityScreen> {
  Facility? _facility;
  ServiceFamily _family = ServiceFamily.consultation;
  ServiceMode _mode = ServiceMode.facility;
  EquipmentModel _equipment = EquipmentModel.providerSupplied;
  late DateTime _day; // a calendar day in EAT, as a UTC-flagged date
  TimeOfDay _from = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _to = const TimeOfDay(hour: 12, minute: 0);
  int _slotMinutes = 30;
  bool _busy = false;
  String? _error;

  static const _families = [
    ServiceFamily.consultation,
    ServiceFamily.nursing,
    ServiceFamily.physiotherapy,
    ServiceFamily.laboratory,
    ServiceFamily.radiology,
    ServiceFamily.pharmacy,
  ];
  static const _modes = [ServiceMode.facility, ServiceMode.homeVisit, ServiceMode.teleConsult];

  @override
  void initState() {
    super.initState();
    final tomorrow = toEat(DateTime.now()).add(const Duration(days: 1));
    _day = DateTime.utc(tomorrow.year, tomorrow.month, tomorrow.day);
  }

  /// The instant of a wall-clock time on the chosen day in EAT.
  DateTime _instant(TimeOfDay t) =>
      DateTime.utc(_day.year, _day.month, _day.day, t.hour, t.minute).subtract(eastAfricaOffset);

  int get _windowMinutes => _instant(_to).difference(_instant(_from)).inMinutes;

  /// The first reason the window cannot be published, or null.
  String? _problem(AppLocalizations l) {
    final start = _instant(_from);
    final now = DateTime.now().toUtc();
    if (_windowMinutes <= 0) return l.availErrOrder;
    if (start.isBefore(now.add(const Duration(minutes: _minLeadMinutes)))) return l.availErrSoon;
    if (_instant(_to).isAfter(now.add(const Duration(days: _maxAheadDays)))) return l.availErrFar;
    if (_windowMinutes % _slotMinutes != 0) return l.availErrFit;
    if (_windowMinutes ~/ _slotMinutes > _maxSlotsPerWindow) return l.availErrMax;
    return null;
  }

  Future<void> _pickDay() async {
    final eatToday = toEat(DateTime.now());
    final first = DateTime(eatToday.year, eatToday.month, eatToday.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(_day.year, _day.month, _day.day),
      firstDate: first,
      lastDate: first.add(const Duration(days: _maxAheadDays)),
    );
    if (picked != null) setState(() => _day = DateTime.utc(picked.year, picked.month, picked.day));
  }

  Future<void> _pickTime(bool from) async {
    final picked = await showTimePicker(context: context, initialTime: from ? _from : _to);
    if (picked == null) return;
    setState(() => from ? _from = picked : _to = picked);
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final facility = _facility;
    if (facility == null || _problem(l) != null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final created = await ref
          .read(availabilityRepositoryProvider)
          .publish(
            facilityId: facility.id,
            family: _family,
            mode: _mode,
            equipmentModel: _equipment,
            startsAt: _instant(_from),
            endsAt: _instant(_to),
            slotMinutes: _slotMinutes,
          );
      messenger.showSnackBar(SnackBar(content: Text(l.availPublished(created.length.toString()))));
      navigator.pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = failureMessage(l, e, conflict: l.availErrOverlap, ruleViolation: l.availErrRule);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final facilities = ref.watch(myFacilitiesProvider);
    final problem = _problem(l);
    return Scaffold(
      appBar: AppBar(title: Text(l.availPublishTitle)),
      body: AsyncBody<List<Facility>>(
        value: facilities,
        onRetry: () => ref.invalidate(myFacilitiesProvider),
        data: (all) {
          final usable = all.where((f) => f.operational).toList();
          if (usable.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(AfyaSpacing.screen),
              child: EmptyView(title: l.availNoFacility, icon: Icons.local_hospital_outlined),
            );
          }
          _facility ??= usable.first;
          final count = problem == null ? _windowMinutes ~/ _slotMinutes : 0;
          return SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(AfyaSpacing.screen),
              children: [
                DropdownButtonFormField<Facility>(
                  initialValue: usable.contains(_facility) ? _facility : usable.first,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l.availFacility),
                  items: [
                    for (final f in usable)
                      DropdownMenuItem(
                        value: f,
                        child: Text(f.displayName, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (f) => setState(() => _facility = f),
                ),
                const SizedBox(height: AfyaSpacing.m),
                DropdownButtonFormField<ServiceFamily>(
                  initialValue: _family,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l.availFamily),
                  items: [for (final f in _families) DropdownMenuItem(value: f, child: Text(f.label(l)))],
                  onChanged: (f) => setState(() => _family = f ?? _family),
                ),
                const SizedBox(height: AfyaSpacing.m),
                DropdownButtonFormField<ServiceMode>(
                  initialValue: _mode,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l.availMode),
                  items: [for (final m in _modes) DropdownMenuItem(value: m, child: Text(m.label(l)))],
                  onChanged: (m) => setState(() => _mode = m ?? _mode),
                ),
                if (_mode == ServiceMode.homeVisit) ...[
                  const SizedBox(height: AfyaSpacing.m),
                  DropdownButtonFormField<EquipmentModel>(
                    initialValue: _equipment,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l.availEquipment),
                    items: [
                      for (final e in const [
                        EquipmentModel.providerSupplied,
                        EquipmentModel.patientSupplied,
                        EquipmentModel.facilitySupplied,
                      ])
                        DropdownMenuItem(
                          value: e,
                          child: Text(e.label(l), overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (e) => setState(() => _equipment = e ?? _equipment),
                  ),
                  const SizedBox(height: AfyaSpacing.xs),
                  Text(l.availEquipmentHint, style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft)),
                ],
                const SizedBox(height: AfyaSpacing.l),
                _PickerTile(
                  icon: Icons.calendar_today_outlined,
                  label: l.availDate,
                  value: Fmt.day(context, _instant(const TimeOfDay(hour: 12, minute: 0))),
                  onTap: _pickDay,
                ),
                const SizedBox(height: AfyaSpacing.s),
                Row(
                  children: [
                    Expanded(
                      child: _PickerTile(
                        icon: Icons.schedule,
                        label: l.availFrom,
                        value: _from.format(context),
                        onTap: () => _pickTime(true),
                      ),
                    ),
                    const SizedBox(width: AfyaSpacing.s),
                    Expanded(
                      child: _PickerTile(
                        icon: Icons.schedule,
                        label: l.availTo,
                        value: _to.format(context),
                        onTap: () => _pickTime(false),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AfyaSpacing.m),
                DropdownButtonFormField<int>(
                  initialValue: _slotMinutes,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l.availSlotLength),
                  items: [
                    for (final m in _slotChoices) DropdownMenuItem(value: m, child: Text(l.availMinutes(m.toString()))),
                  ],
                  onChanged: (m) => setState(() => _slotMinutes = m ?? _slotMinutes),
                ),
                const SizedBox(height: AfyaSpacing.m),
                if (problem != null)
                  InlineMessage(problem, tone: Tone.warning)
                else
                  InlineMessage(l.availSlotCount(count.toString()), tone: Tone.info),
                if (_error != null) ...[
                  const SizedBox(height: AfyaSpacing.s),
                  InlineMessage(_error!, tone: Tone.danger),
                ],
                const SizedBox(height: AfyaSpacing.l),
                BusyButton(label: l.availPublish, busy: _busy, onPressed: problem == null ? _submit : null),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({required this.icon, required this.label, required this.value, required this.onTap});

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: '$label: $value',
      child: InkWell(
        borderRadius: BorderRadius.circular(AfyaSpacing.radius),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: AfyaSpacing.m, vertical: AfyaSpacing.s + 2),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AfyaSpacing.radius),
            border: Border.all(color: AfyaColors.hairline),
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: AfyaColors.primary),
              const SizedBox(width: AfyaSpacing.s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: theme.textTheme.labelSmall?.copyWith(color: AfyaColors.inkHint)),
                    Text(value, style: theme.textTheme.titleSmall, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
