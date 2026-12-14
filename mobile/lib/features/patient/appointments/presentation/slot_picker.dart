import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/constants/east_africa_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/discovery_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/state_views.dart';

/// How far ahead slots are shown. The API allows at most 31 days.
const slotWindowDays = 14;

/// Shows the open slots of one provider as a day strip and time chips (designs 14 and 15). Used for booking and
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
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(Fmt.month(context, selectedDay), style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: AfyaSpacing.s),
            SizedBox(
              height: 96,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: days.length,
                separatorBuilder: (_, _) => const SizedBox(width: AfyaSpacing.s),
                itemBuilder: (context, i) {
                  final d = days[i];
                  final selected = d == selectedDay;
                  return Semantics(
                    button: true,
                    selected: selected,
                    label: Fmt.day(context, d),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AfyaSpacing.radius),
                      onTap: () => setState(() {
                        _day = d;
                        _slot = null;
                        widget.onSelected(null);
                      }),
                      child: Container(
                        width: 76,
                        padding: const EdgeInsets.symmetric(vertical: AfyaSpacing.s, horizontal: 4),
                        decoration: BoxDecoration(
                          color: selected ? AfyaColors.primary : Colors.white,
                          borderRadius: BorderRadius.circular(AfyaSpacing.radius),
                          border: Border.all(color: selected ? AfyaColors.primary : AfyaColors.hairline),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Full Swahili weekday names ("Jumatatu") are long and cannot be
                            // shortened without becoming ambiguous ("Jum"), so scale to fit.
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                Fmt.weekday(context, d),
                                maxLines: 1,
                                style: TextStyle(color: selected ? Colors.white : AfyaColors.inkSoft),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              Fmt.dayOfMonth(d),
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: selected ? Colors.white : AfyaColors.ink,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              Fmt.shortMonth(context, d),
                              style: TextStyle(fontSize: 11, color: selected ? Colors.white70 : AfyaColors.inkHint),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AfyaSpacing.m),
            Text(l.availableTimes, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: AfyaSpacing.s),
            Wrap(
              spacing: AfyaSpacing.s,
              runSpacing: AfyaSpacing.s,
              children: [
                for (final s in daySlots)
                  ChoiceChip(
                    showCheckmark: false,
                    backgroundColor: Colors.white,
                    selectedColor: AfyaColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: _slot?.id == s.id ? AfyaColors.primary : AfyaColors.hairline),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _slot?.id == s.id ? Colors.white : AfyaColors.ink,
                    ),
                    label: Text(
                      several
                          ? '${Fmt.time(context, s.startsAt)} · ${s.mode.label(l)} · ${s.facilityName}'
                          : Fmt.time(context, s.startsAt),
                    ),
                    selected: _slot?.id == s.id,
                    onSelected: (on) {
                      setState(() => _slot = on ? s : null);
                      widget.onSelected(_slot);
                    },
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}
