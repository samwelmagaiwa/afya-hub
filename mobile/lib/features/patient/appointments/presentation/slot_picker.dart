import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/providers.dart';
import '../../../../core/constants/east_africa_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/discovery_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/state_views.dart';

/// How far ahead slots are shown. The API allows at most 31 days.
const slotWindowDays = 14;

/// Shows the open slots of one provider as a month calendar and a grid of time chips (designs 14 and 15). Used for booking and
/// for rescheduling. The chosen slot goes up through [onSelected]; nothing is sent from here.
class SlotPicker extends ConsumerStatefulWidget {
  const SlotPicker({super.key, required this.providerId, required this.onSelected, this.facilityId, this.mode});

  final String providerId;
  final String? facilityId;
  final ServiceMode? mode;
  final ValueChanged<OpenSlot?> onSelected;

  @override
  ConsumerState<SlotPicker> createState() => _SlotPickerState();
}

class _SlotPickerState extends ConsumerState<SlotPicker> {
  late Future<List<OpenSlot>> _future;
  DateTime? _day;
  DateTime? _month;
  OpenSlot? _slot;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<OpenSlot>> _load() {
    final now = DateTime.now().toUtc();
    return ref
        .read(discoveryRepositoryProvider)
        .slots(
          widget.providerId,
          from: now,
          to: now.add(const Duration(days: slotWindowDays)),
          facilityId: widget.facilityId,
          mode: widget.mode,
        );
  }

  void _retry() => setState(() {
    _future = _load();
    _day = null;
    _month = null;
    _slot = null;
    widget.onSelected(null);
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FutureBuilder<List<OpenSlot>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(padding: EdgeInsets.all(AfyaSpacing.l), child: LoadingView());
        }
        if (snapshot.hasError) {
          return ErrorView(error: snapshot.error!, onRetry: _retry);
        }
        final slots = snapshot.data!;
        if (slots.isEmpty) {
          return EmptyView(icon: Icons.event_busy_outlined, title: l.noSlotsTitle, message: l.noSlotsBody);
        }
        final byDay = <DateTime, List<OpenSlot>>{};
        for (final s in slots) {
          byDay.putIfAbsent(startOfEatDay(s.startsAt), () => []).add(s);
        }
        final days = byDay.keys.toList()..sort();
        final selectedDay = _day != null && byDay.containsKey(_day) ? _day! : days.first;
        final daySlots = byDay[selectedDay]!;
        final several = daySlots.map((s) => '${s.facilityId}${s.mode.wire}').toSet().length > 1;
        final months = _monthsOf(days);
        final shown = _month != null && months.contains(_month) ? _month! : _monthOf(selectedDay);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _MonthCalendar(
              month: shown,
              months: months,
              daysWithSlots: byDay.keys.toSet(),
              selected: selectedDay,
              onMonth: (m) => setState(() => _month = m),
              onDay: (d) => setState(() {
                _day = d;
                _month = _monthOf(d);
                _slot = null;
                widget.onSelected(null);
              }),
            ),
            const SizedBox(height: AfyaSpacing.l - 4),
            Text(l.availableTimes, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: AfyaSpacing.s + 2),
            LayoutBuilder(
              builder: (context, box) {
                // Three columns as in the design; with several places or modes the label is long, so one per row.
                final columns = several ? 1 : 3;
                final width = (box.maxWidth - (columns - 1) * AfyaSpacing.s) / columns;
                return Wrap(
                  spacing: AfyaSpacing.s,
                  runSpacing: AfyaSpacing.s,
                  children: [
                    for (final s in daySlots)
                      SizedBox(
                        width: width,
                        child: _TimeChip(
                          label: several
                              ? '${Fmt.time(context, s.startsAt)} · ${s.mode.label(l)} · ${s.facilityName}'
                              : Fmt.time(context, s.startsAt),
                          selected: _slot?.id == s.id,
                          onTap: () {
                            setState(() => _slot = _slot?.id == s.id ? null : s);
                            widget.onSelected(_slot);
                          },
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        );
      },
    );
  }
}

/// First day of the EAT month of [day], as a UTC-flagged calendar date (no time zone is applied again).
DateTime _monthOf(DateTime day) {
  final eat = toEat(day);
  return DateTime.utc(eat.year, eat.month);
}

List<DateTime> _monthsOf(List<DateTime> days) => {for (final d in days) _monthOf(d)}.toList()..sort();

/// Weekday heading for the calendar, Sunday first. Swahili names the weekdays by number, so they are shortened the way
/// people write them ("J.tatu" for Jumatatu); Alhamisi and Ijumaa keep their own names, cut to fit.
String _weekdayHeading(String locale, int sundayFirstIndex) {
  const sw = ['J.pili', 'J.tatu', 'J.nne', 'J.tano', 'Alh.', 'Ijum.', 'J.mosi'];
  if (locale.startsWith('sw')) return sw[sundayFirstIndex];
  // 2 Jun 2024 was a Sunday.
  return DateFormat.E(locale).format(DateTime.utc(2024, 6, 2 + sundayFirstIndex));
}

/// One time on the grid: a soft tile, filled blue when chosen.
class _TimeChip extends StatelessWidget {
  const _TimeChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AfyaColors.primary : AfyaColors.field,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: selected ? AfyaColors.primary : AfyaColors.hairline),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w600, color: selected ? Colors.white : AfyaColors.ink),
            ),
          ),
        ),
      ),
    );
  }
}

/// A month grid (design 14). Only days with an open slot can be chosen; the others are dimmed. The arrows move between
/// the months that have slots, so the person is never sent to an empty month. Weeks start on Sunday, as in the design.
class _MonthCalendar extends StatelessWidget {
  const _MonthCalendar({
    required this.month,
    required this.months,
    required this.daysWithSlots,
    required this.selected,
    required this.onMonth,
    required this.onDay,
  });

  final DateTime month;
  final List<DateTime> months;
  final Set<DateTime> daysWithSlots;
  final DateTime selected;
  final ValueChanged<DateTime> onMonth;
  final ValueChanged<DateTime> onDay;

  /// The instant that [startOfEatDay] gives for the EAT calendar date [date].
  static DateTime _key(DateTime date) => DateTime.utc(date.year, date.month, date.day).subtract(eastAfricaOffset);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final index = months.indexOf(month);
    final canBack = index > 0;
    final canForward = index >= 0 && index < months.length - 1;
    final lead = month.weekday % 7; // Sunday = 0
    final length = DateTime.utc(month.year, month.month + 1, 0).day;
    final cells = ((lead + length) / 7).ceil() * 7;
    final selectedEat = toEat(selected);

    Widget arrow(IconData icon, bool enabled, String tooltip, VoidCallback onTap) => IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      onPressed: enabled ? onTap : null,
      icon: Icon(icon, color: enabled ? AfyaColors.ink : AfyaColors.hairline),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(AfyaSpacing.m, AfyaSpacing.s, AfyaSpacing.m, AfyaSpacing.m),
      decoration: BoxDecoration(
        color: AfyaColors.field,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AfyaColors.hairline),
        boxShadow: afyaCardShadow,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  DateFormat.yMMMM(locale).format(month),
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              arrow(
                Icons.chevron_left,
                canBack,
                MaterialLocalizations.of(context).previousMonthTooltip,
                () => onMonth(months[index - 1]),
              ),
              arrow(
                Icons.chevron_right,
                canForward,
                MaterialLocalizations.of(context).nextMonthTooltip,
                () => onMonth(months[index + 1]),
              ),
            ],
          ),
          const SizedBox(height: AfyaSpacing.s),
          Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Center(
                    child: ExcludeSemantics(
                      child: Text(
                        _weekdayHeading(locale, i),
                        maxLines: 1,
                        overflow: TextOverflow.clip,
                        style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AfyaSpacing.xs),
          for (var row = 0; row < cells ~/ 7; row++)
            Row(
              children: [
                for (var col = 0; col < 7; col++)
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        final dayNumber = row * 7 + col - lead + 1;
                        if (dayNumber < 1 || dayNumber > length) return const SizedBox(height: 44);
                        final date = DateTime.utc(month.year, month.month, dayNumber);
                        final key = _key(date);
                        final available = daysWithSlots.contains(key);
                        final isSelected =
                            selectedEat.year == date.year &&
                            selectedEat.month == date.month &&
                            selectedEat.day == date.day;
                        return Semantics(
                          button: available,
                          enabled: available,
                          selected: isSelected,
                          label: DateFormat.yMMMEd(locale).format(date),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: available ? () => onDay(key) : null,
                            child: Container(
                              height: 44,
                              alignment: Alignment.center,
                              child: Container(
                                width: 38,
                                height: 38,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isSelected ? AfyaColors.primary : null,
                                ),
                                child: Text(
                                  '$dayNumber',
                                  style: TextStyle(
                                    fontWeight: available ? FontWeight.w800 : FontWeight.w400,
                                    color: isSelected
                                        ? Colors.white
                                        : available
                                        ? AfyaColors.ink
                                        : AfyaColors.inkHint.withValues(alpha: 0.55),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
