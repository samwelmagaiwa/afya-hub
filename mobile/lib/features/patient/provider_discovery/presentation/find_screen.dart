import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/discovery_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/state_views.dart';
import '../data/discovery_repository.dart';
import '../data/location_service.dart';
import 'facility_detail_screen.dart';
import 'provider_profile_screen.dart';

/// Find a provider or a facility near a place (designs 11, 12, 13). The place is the phone's position when the
/// person allows it, or a city they pick; it is used for one request and is never stored or logged.
class FindScreen extends ConsumerStatefulWidget {
  const FindScreen({super.key, this.initialTab = 0});

  /// 0 = providers, 1 = facilities.
  final int initialTab;

  @override
  ConsumerState<FindScreen> createState() => _FindScreenState();
}

class _FindScreenState extends ConsumerState<FindScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this, initialIndex: widget.initialTab);
  final _text = TextEditingController();

  SearchPlace? _place;
  String? _placeLabel;
  ServiceFamily? _service;
  ServiceMode? _mode;
  Profession? _profession;
  bool _openNow = false;
  int? _radius;
  String? _locationNote;

  Future<SearchResult<ProviderResult>>? _providers;
  Future<SearchResult<FacilityResult>>? _facilities;

  @override
  void initState() {
    super.initState();
    // Keeps the pill tabs in step when the lists are swiped.
    _tabs.addListener(() {
      if (!_tabs.indexIsChanging && mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    _text.dispose();
    super.dispose();
  }

  DiscoveryQuery _query() => DiscoveryQuery(
    place: _place!,
    service: _service,
    mode: _mode,
    profession: _profession,
    openNow: _openNow,
    radiusKm: _radius,
    text: _text.text,
  );

  void _search() {
    if (_place == null) return;
    final repo = ref.read(discoveryRepositoryProvider);
    final q = _query();
    final providers = repo.providers(q);
    final facilities = repo.facilities(q);
    // Both lists load at once but only one tab is on screen. An error in the other one is shown when its tab opens
    // (the FutureBuilder still sees it); `ignore` only stops it being reported as unhandled until then.
    providers.ignore();
    facilities.ignore();
    setState(() {
      _providers = providers;
      _facilities = facilities;
    });
  }

  Future<void> _useDeviceLocation() async {
    final l = AppLocalizations.of(context);
    final result = await ref.read(locationServiceProvider).currentPlace();
    if (!mounted) return;
    if (result.outcome == LocationOutcome.ok) {
      setState(() {
        _place = result.place;
        _placeLabel = l.myLocation;
        _locationNote = null;
      });
      _search();
    } else {
      setState(
        () => _locationNote = switch (result.outcome) {
          LocationOutcome.denied || LocationOutcome.deniedForever => l.locationDenied,
          LocationOutcome.serviceOff => l.locationOff,
          _ => l.locationUnavailable,
        },
      );
    }
  }

  void _pickCity(NamedPlace city) {
    final l = AppLocalizations.of(context);
    setState(() {
      _place = city.place;
      _placeLabel = _cityName(l, city.key);
      _locationNote = null;
    });
    _search();
  }

  static String _cityName(AppLocalizations l, String key) => switch (key) {
    'dar' => l.cityDar,
    'dodoma' => l.cityDodoma,
    'arusha' => l.cityArusha,
    'mwanza' => l.cityMwanza,
    'mbeya' => l.cityMbeya,
    _ => l.cityZanzibar,
  };

  Future<void> _filters() async {
    final l = AppLocalizations.of(context);
    var service = _service;
    var mode = _mode;
    var profession = _profession;
    var openNow = _openNow;
    var radius = _radius;
    final apply = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) => SafeArea(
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
                  Text(l.filtersTitle, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: AfyaSpacing.m),
                  _optionalChoice<ServiceFamily>(
                    context,
                    label: l.filterService,
                    value: service,
                    items: const [
                      ServiceFamily.consultation,
                      ServiceFamily.nursing,
                      ServiceFamily.physiotherapy,
                      ServiceFamily.pharmacy,
                      ServiceFamily.laboratory,
                      ServiceFamily.radiology,
                    ],
                    labelOf: (v) => v.label(l),
                    onChanged: (v) => setSheet(() {
                      service = v;
                      if (v == null) mode = null;
                    }),
                  ),
                  const SizedBox(height: AfyaSpacing.m),
                  if (service != null)
                    _optionalChoice<ServiceMode>(
                      context,
                      label: l.filterMode,
                      value: mode,
                      items: const [ServiceMode.facility, ServiceMode.homeVisit, ServiceMode.teleConsult],
                      labelOf: (v) => v.label(l),
                      onChanged: (v) => setSheet(() => mode = v),
                    ),
                  if (service != null) const SizedBox(height: AfyaSpacing.m),
                  _optionalChoice<Profession>(
                    context,
                    label: l.filterProfession,
                    value: profession,
                    items: const [
                      Profession.medicalPractitioner,
                      Profession.dentist,
                      Profession.nurse,
                      Profession.midwife,
                      Profession.pharmacist,
                      Profession.laboratoryPractitioner,
                      Profession.laboratoryTechnician,
                      Profession.radiographer,
                      Profession.physiotherapist,
                    ],
                    labelOf: (v) => v.label(l),
                    onChanged: (v) => setSheet(() => profession = v),
                  ),
                  const SizedBox(height: AfyaSpacing.m),
                  _optionalChoice<int>(
                    context,
                    label: l.filterRadius,
                    value: radius,
                    items: const [5, 10, 20, 50],
                    labelOf: (v) => '$v km',
                    onChanged: (v) => setSheet(() => radius = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.filterOpenNow),
                    value: openNow,
                    onChanged: (v) => setSheet(() => openNow = v),
                  ),
                  const SizedBox(height: AfyaSpacing.s),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setSheet(() {
                            service = null;
                            mode = null;
                            profession = null;
                            radius = null;
                            openNow = false;
                          }),
                          child: Text(l.filtersReset),
                        ),
                      ),
                      const SizedBox(width: AfyaSpacing.s),
                      Expanded(
                        child: FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.filtersApply)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (apply == true) {
      setState(() {
        _service = service;
        _mode = mode;
        _profession = profession;
        _openNow = openNow;
        _radius = radius;
      });
      _search();
    }
  }

  Widget _optionalChoice<T>(
    BuildContext context, {
    required String label,
    required T? value,
    required List<T> items,
    required String Function(T) labelOf,
    required ValueChanged<T?> onChanged,
  }) {
    final l = AppLocalizations.of(context);
    return DropdownButtonFormField<T?>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        DropdownMenuItem<T?>(value: null, child: Text(l.filterAny)),
        for (final i in items) DropdownMenuItem<T?>(value: i, child: Text(labelOf(i))),
      ],
      onChanged: onChanged,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final hasFilters = _service != null || _profession != null || _openNow || _radius != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.findTitle),
        actions: [
          IconButton(
            tooltip: l.filtersTitle,
            onPressed: _place == null ? null : _filters,
            icon: Badge(isLabelVisible: hasFilters, backgroundColor: AfyaColors.badge, child: const Icon(Icons.tune)),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AfyaSpacing.screen, AfyaSpacing.s, AfyaSpacing.screen, AfyaSpacing.s),
            child: Semantics(
              button: true,
              label: _placeLabel ?? l.choosePlace,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _placeSheet,
                child: Container(
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: AfyaSpacing.m),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AfyaColors.hairline),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.search, color: AfyaColors.inkHint),
                      const SizedBox(width: AfyaSpacing.s + 2),
                      Expanded(
                        child: Text(
                          _placeLabel ?? l.choosePlace,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: _placeLabel == null ? AfyaColors.inkHint : AfyaColors.ink),
                        ),
                      ),
                      const Icon(Icons.my_location, size: 18, color: AfyaColors.primary),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_place != null) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AfyaSpacing.screen),
              child: PillTabs(
                labels: [l.tabProviders, l.tabFacilities],
                selected: _tabs.index,
                onSelected: (i) => _tabs.animateTo(i),
              ),
            ),
            if (_tabs.index == 0)
              SizedBox(
                height: 56,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: AfyaSpacing.screen, vertical: AfyaSpacing.s + 2),
                  children: [
                    for (final c in <Profession?>[
                      null,
                      Profession.medicalPractitioner,
                      Profession.nurse,
                      Profession.dentist,
                      Profession.midwife,
                      Profession.pharmacist,
                      Profession.physiotherapist,
                    ]) ...[
                      ChoiceChip(
                        showCheckmark: false,
                        label: Text(c == null ? l.filterAll : c.label(l)),
                        selected: _profession == c,
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: _profession == c ? Colors.white : AfyaColors.ink,
                        ),
                        onSelected: (_) {
                          setState(() => _profession = c);
                          _search();
                        },
                      ),
                      const SizedBox(width: AfyaSpacing.s),
                    ],
                  ],
                ),
              )
            else
              const SizedBox(height: AfyaSpacing.s),
          ],
          Expanded(
            child: _place == null
                ? _ChoosePlace(
                    note: _locationNote,
                    onDevice: _useDeviceLocation,
                    onCity: _pickCity,
                    cityName: _cityName,
                  )
                : TabBarView(
                    controller: _tabs,
                    children: [
                      _Results<ProviderResult>(
                        future: _providers,
                        onRetry: _search,
                        builder: (p) => _ProviderTile(result: p),
                      ),
                      Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: AfyaSpacing.screen),
                            child: TextField(
                              controller: _text,
                              textInputAction: TextInputAction.search,
                              maxLength: 60,
                              onSubmitted: (_) => _search(),
                              decoration: InputDecoration(
                                hintText: l.searchFacilityHint,
                                prefixIcon: const Icon(Icons.search),
                                counterText: '',
                              ),
                            ),
                          ),
                          Expanded(
                            child: _Results<FacilityResult>(
                              future: _facilities,
                              onRetry: _search,
                              builder: (f) => _FacilityTile(result: f),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _placeSheet() async {
    final l = AppLocalizations.of(context);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              leading: const Icon(Icons.my_location),
              title: Text(l.useMyLocation),
              subtitle: Text(l.locationPrivacy),
              onTap: () {
                Navigator.pop(context);
                _useDeviceLocation();
              },
            ),
            const Divider(),
            for (final c in namedPlaces)
              ListTile(
                leading: const Icon(Icons.location_city_outlined),
                title: Text(_cityName(l, c.key)),
                onTap: () {
                  Navigator.pop(context);
                  _pickCity(c);
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _ChoosePlace extends StatelessWidget {
  const _ChoosePlace({required this.note, required this.onDevice, required this.onCity, required this.cityName});

  final String? note;
  final VoidCallback onDevice;
  final ValueChanged<NamedPlace> onCity;
  final String Function(AppLocalizations, String) cityName;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(AfyaSpacing.screen),
      children: [
        Text(l.choosePlaceTitle, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AfyaSpacing.s),
        Text(l.locationPrivacy),
        if (note != null) ...[const SizedBox(height: AfyaSpacing.m), InlineMessage(note!, tone: Tone.warning)],
        const SizedBox(height: AfyaSpacing.m),
        FilledButton.icon(onPressed: onDevice, icon: const Icon(Icons.my_location), label: Text(l.useMyLocation)),
        const SizedBox(height: AfyaSpacing.l),
        Text(l.orPickCity, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: AfyaSpacing.s),
        Wrap(
          spacing: AfyaSpacing.s,
          runSpacing: AfyaSpacing.s,
          children: [
            for (final c in namedPlaces) ActionChip(label: Text(cityName(l, c.key)), onPressed: () => onCity(c)),
          ],
        ),
      ],
    );
  }
}

class _Results<T> extends StatelessWidget {
  const _Results({required this.future, required this.onRetry, required this.builder});

  final Future<SearchResult<T>>? future;
  final VoidCallback onRetry;
  final Widget Function(T) builder;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (future == null) return const SizedBox.shrink();
    return FutureBuilder<SearchResult<T>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) return const LoadingView();
        if (snapshot.hasError) return ErrorView(error: snapshot.error!, onRetry: onRetry);
        final result = snapshot.data!;
        if (result.items.isEmpty) {
          return EmptyView(
            icon: Icons.search_off,
            title: l.noResultsTitle,
            message: l.noResultsBody(result.searchedRadiusKm.toString()),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(AfyaSpacing.screen),
          children: [
            if (result.expanded) ...[
              InlineMessage(l.searchWidened(result.searchedRadiusKm.toString()), tone: Tone.info),
              const SizedBox(height: AfyaSpacing.s),
            ],
            for (final item in result.items) ...[builder(item), const SizedBox(height: AfyaSpacing.s)],
          ],
        );
      },
    );
  }
}

class _OpenChip extends StatelessWidget {
  const _OpenChip(this.open);

  final bool? open;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (open == null) return const SizedBox.shrink();
    return StatusChip(label: open! ? l.openNow : l.closedNow, tone: open! ? Tone.success : Tone.neutral);
  }
}

class _ProviderTile extends StatelessWidget {
  const _ProviderTile({required this.result});

  final ProviderResult result;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final p = result;
    void open() =>
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ProviderProfileScreen(provider: p)));
    return SoftCard(
      onTap: open,
      child: Row(
        children: [
          InitialsAvatar(name: p.displayName, radius: 28),
          const SizedBox(width: AfyaSpacing.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.displayName, style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(p.profession.label(l), style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft)),
                Text(
                  '${p.facility.name} · ${Fmt.distance(context, p.facility.distanceKm)}',
                  style: theme.textTheme.labelSmall?.copyWith(color: AfyaColors.inkHint),
                ),
                if (p.facility.openNow != null) ...[const SizedBox(height: 6), _OpenChip(p.facility.openNow)],
              ],
            ),
          ),
          const SizedBox(width: AfyaSpacing.s),
          FilledButton(
            onPressed: open,
            style: FilledButton.styleFrom(
              minimumSize: const Size(64, 36),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              shape: const StadiumBorder(),
            ),
            child: Text(l.bookShort),
          ),
        ],
      ),
    );
  }
}

class _FacilityTile extends StatelessWidget {
  const _FacilityTile({required this.result});

  final FacilityResult result;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = result;
    return SoftCard(
      onTap: () =>
          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => FacilityDetailScreen(facility: f))),
      child: Row(
        children: [
          const CircleIcon(Icons.local_hospital_outlined, size: 56),
          const SizedBox(width: AfyaSpacing.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(f.name, style: Theme.of(context).textTheme.titleSmall),
                Text(
                  '${f.type.label(l)} · ${Fmt.distance(context, f.distanceKm)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft),
                ),
                Text(
                  f.addressText,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AfyaColors.inkHint),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          _OpenChip(f.openNow),
        ],
      ),
    );
  }
}
