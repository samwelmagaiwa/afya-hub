import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/errors/api_failure.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../provider/consultations/presentation/encounter_screen.dart';
import '../../emergency/presentation/emergency_screen.dart';
import '../data/telehealth_repository.dart';
import '../data/video_engine.dart';

/// How often the screen asks the server where the visit stands.
const videoVisitPollInterval = Duration(seconds: 5);

/// The waits between tries to renew a token when the network or the server fails for a moment. The video library asks
/// about half a minute before the old token runs out.
const videoRenewRetryDelays = [Duration(seconds: 2), Duration(seconds: 5), Duration(seconds: 10)];

/// A video visit: the notice and waiting room for the patient, admission and the end for the clinician, and the call.
/// Which side the person is on comes from the server, which also decides every step.
class VideoVisitScreen extends ConsumerStatefulWidget {
  const VideoVisitScreen({super.key, required this.appointmentId, this.recordCompleted = false});

  final String appointmentId;

  /// The consultation record is completed, so only a visit that is still open can be gone back to.
  final bool recordCompleted;

  @override
  ConsumerState<VideoVisitScreen> createState() => _VideoVisitScreenState();
}

class _VideoVisitScreenState extends ConsumerState<VideoVisitScreen> {
  late final VideoEngine _engine = ref.read(videoEngineProvider);
  late final TelehealthRepository _repository = ref.read(telehealthRepositoryProvider);

  VideoVisit? _visit;
  Object? _loadError;
  String? _error;
  String? _notice;
  Timer? _poll;
  StreamSubscription<VideoEvent>? _events;
  bool _busy = false;
  bool _inCall = false;
  bool _otherPresent = false;
  bool _microphone = true;
  bool _camera = true;
  bool _understood = false;
  bool _inTanzania = false;

  /// Put the answers about where the visit stands in order, so that one that is out of date is never shown, however late
  /// it arrives. A poll counts from when it was sent; the answer to an action counts from when it arrives, because a poll
  /// sent while the action was still under way may have been answered before it took effect.
  int _asked = 0;
  int _shown = 0;

  /// Counts joins, so that work started for one call never touches a later one.
  int _joins = 0;

  /// Renewals run one after another, so that the newest answer about the other side is applied last.
  Future<bool> _renewals = Future.value(true);

  @override
  void initState() {
    super.initState();
    _events = _engine.events.listen(_onEvent);
    _open();
  }

  @override
  void dispose() {
    _poll?.cancel();
    _events?.cancel();
    // The camera and microphone never stay on after the screen is gone.
    unawaited(_engine.leave());
    super.dispose();
  }

  Future<void> _open() async {
    setState(() => _loadError = null);
    final asked = ++_asked;
    try {
      final visit = await _repository.open(widget.appointmentId);
      if (!mounted) return;
      _shown = asked;
      setState(() => _visit = visit);
      _poll ??= Timer.periodic(videoVisitPollInterval, (_) => _refresh());
    } catch (e) {
      if (mounted) setState(() => _loadError = e);
    }
  }

  Future<void> _refresh() async {
    final current = _visit;
    if (current == null || current.ended) return;
    final asked = ++_asked;
    try {
      await _apply(await _repository.get(current.id), asked);
    } on ApiFailure catch (e) {
      // No longer allowed to see it: stop the call. Anything else is tried again at the next tick.
      if (asked < _shown) return;
      if (e.kind == FailureKind.notFound || e.kind == FailureKind.unauthorized || e.kind == FailureKind.forbidden) {
        await _leaveCall();
      }
    }
  }

  /// The server's word wins: an ended visit or a removed patient leaves the call at once, without waiting for the
  /// video provider to act.
  Future<void> _apply(VideoVisit visit, int order) async {
    // An ended visit stays ended.
    if (!mounted || order < _shown || (_visit?.ended == true && !visit.ended)) return;
    _shown = order;
    final patientMoved = _visit?.patientState != visit.patientState;
    setState(() => _visit = visit);
    if (visit.ended || (!visit.asProvider && visit.patientState != PatientState.admitted)) {
      if (visit.ended) _poll?.cancel();
      await _leaveCall();
    } else if (visit.asProvider && patientMoved && _inCall) {
      // A patient let back in has a new number. Ask for it now rather than when the token next expires.
      unawaited(_renewInTurn());
    }
  }

  Future<void> _step(Future<VideoVisit> Function() action, {String? ruleViolation}) async {
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final visit = await action();
      await _apply(visit, ++_asked);
    } catch (e) {
      if (mounted) {
        final refused = ruleViolation ?? l.videoNotNow;
        setState(() => _error = failureMessage(l, e, ruleViolation: refused, conflict: l.videoChanged));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _renewInTurn() => _renewals = _renewals.then((_) => _renew());

  /// A fresh token, for which the server repeats every check, and with it the other side's current number. A passing
  /// failure is tried again while the old token may still last. False when the call cannot be renewed.
  Future<bool> _renew() async {
    final join = _joins;
    bool superseded() => !mounted || !_inCall || join != _joins;
    for (final wait in [Duration.zero, ...videoRenewRetryDelays]) {
      if (wait > Duration.zero) await Future<void>.delayed(wait);
      if (superseded()) return true;
      try {
        final details = await _repository.joinToken(_visit!.id);
        if (superseded()) return true;
        await _engine.renew(details.token);
        await _engine.watch(details.otherUid);
        return true;
      } on ApiFailure catch (e) {
        if (!e.retryable) return false;
      } catch (_) {
        // The video library did not take it: the next try asks again.
      }
    }
    return false;
  }

  Future<void> _join() async {
    final l = AppLocalizations.of(context);
    final id = _visit!.id;
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      if (!await _engine.requestPermissions()) {
        _report('PERMISSION_DENIED');
        if (mounted) setState(() => _error = l.videoPermissionNeeded);
        return;
      }
      final details = await _repository.joinToken(id);
      if (!mounted) return;
      // In the call from here, so that nothing the connection reports while joining is missed, and a removal that
      // arrives meanwhile still leaves.
      setState(() {
        _joins++;
        _inCall = true;
        _microphone = true;
        _camera = true;
      });
      try {
        await _engine.join(details);
      } catch (_) {
        _report('JOIN_FAILED');
        if (mounted) {
          setState(() {
            _inCall = false;
            _otherPresent = false;
            _error = l.videoJoinFailed;
          });
        }
        return;
      }
      if (!mounted) {
        await _engine.leave();
        return;
      }
      // The video views exist only now.
      setState(() {});
    } catch (e) {
      if (mounted) setState(() => _error = failureMessage(l, e, ruleViolation: l.videoNotNow, conflict: l.videoChanged));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _leaveCall() async {
    if (!_inCall) return;
    setState(() {
      _inCall = false;
      _otherPresent = false;
    });
    await _engine.leave();
  }

  Future<void> _onEvent(VideoEvent event) async {
    if (!mounted || !_inCall) return;
    final l = AppLocalizations.of(context);
    switch (event) {
      case VideoEvent.otherJoined:
        setState(() => _otherPresent = true);
      case VideoEvent.otherLeft:
        setState(() => _otherPresent = false);
      case VideoEvent.reconnecting:
        setState(() => _notice = l.videoReconnecting);
        _report('NETWORK_LOST');
      case VideoEvent.reconnected:
        setState(() => _notice = null);
        _report('RECONNECTED');
      case VideoEvent.tokenExpiring:
        final join = _joins;
        if (!await _renewInTurn() && mounted && _inCall && join == _joins) {
          await _leaveCall();
          if (mounted) setState(() => _error = l.videoDisconnected);
          await _refresh();
        }
      case VideoEvent.removed:
      case VideoEvent.failed:
        await _leaveCall();
        if (mounted) setState(() => _error = l.videoDisconnected);
        await _refresh();
    }
  }

  /// Best effort: a report that cannot be sent is not worth interrupting anyone for.
  void _report(String problem) {
    final id = _visit?.id;
    if (id == null) return;
    unawaited(_repository.reportProblem(id, problem).catchError((Object _) {}));
  }

  Future<void> _endVisit() async {
    final choice = await showDialog<(String, bool)>(context: context, builder: (_) => const _EndDialog());
    if (choice == null || !mounted) return;
    await _step(
      () => _repository.end(_visit!.id, outcome: choice.$1, identityConfirmed: choice.$2),
      // The dialog already insists on the identity check, so what is left to refuse is a patient never let in.
      ruleViolation: AppLocalizations.of(context).videoEndNeedsPatient,
    );
  }

  Future<void> _notes() async {
    final l = AppLocalizations.of(context);
    setState(() => _error = null);
    try {
      final encounter = await ref.read(encounterRepositoryProvider).start(widget.appointmentId);
      if (!mounted) return;
      // This screen stays underneath, so the call goes on while the clinician writes.
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EncounterScreen(encounterId: encounter.id)));
    } catch (e) {
      if (mounted) setState(() => _error = failureMessage(l, e, conflict: l.encounterStartConflict, ruleViolation: l.encounterStartRule));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final visit = _visit;
    return Scaffold(
      appBar: AppBar(title: Text(l.videoVisitTitle)),
      body: visit == null
          ? (_loadError == null
                ? const LoadingView()
                : ListView(
                    padding: const EdgeInsets.all(AfyaSpacing.screen),
                    children: [
                      InlineMessage(
                        failureMessage(
                          l,
                          _loadError!,
                          ruleViolation: widget.recordCompleted ? l.videoEnded : l.videoNotNow,
                          conflict: l.videoEndedReopen,
                        ),
                      ),
                      const SizedBox(height: AfyaSpacing.m),
                      OutlinedButton(onPressed: _open, child: Text(l.retry)),
                    ],
                  ))
          : ListView(
              padding: const EdgeInsets.all(AfyaSpacing.screen),
              children: _spaced([
                if (_error != null) InlineMessage(_error!),
                if (_notice != null) InlineMessage(_notice!, tone: Tone.warning),
                if (visit.ended) ..._ended(l, visit) else if (visit.asProvider) ..._provider(l, visit) else ..._patient(l, visit),
              ]),
            ),
    );
  }

  List<Widget> _spaced(List<Widget> children) => [
    for (final child in children) ...[child, const SizedBox(height: AfyaSpacing.s)],
  ];

  List<Widget> _ended(AppLocalizations l, VideoVisit v) => [
    InlineMessage(l.videoEnded, tone: Tone.info),
    // The platform's own outcomes do not say that a consultation took place, so they never point to its record.
    Text(switch (v.outcome) {
      'COMPLETED' => l.videoNextRecords,
      'NEEDS_IN_PERSON' => l.videoNextInPerson,
      'TECHNICAL_FAILURE' || 'NOT_HELD' => l.videoNextNotHeld,
      'WINDOW_CLOSED' => l.videoNextTimeOver,
      _ => l.videoNextClosed,
    }),
    FilledButton(onPressed: () => Navigator.of(context).maybePop(), child: Text(l.done)),
  ];

  List<Widget> _patient(AppLocalizations l, VideoVisit v) {
    final summary = SoftCard(
      child: Column(
        children: [
          DetailRow(icon: Icons.medical_services_outlined, label: l.videoClinician, value: v.providerName),
          DetailRow(icon: Icons.schedule, label: l.labelTime, value: Fmt.dayAndTime(context, v.startsAt)),
          DetailRow(icon: Icons.badge_outlined, label: l.labelPatientRef, value: v.patientPublicId),
        ],
      ),
    );
    if (_inCall) return [..._call(l), Text(l.videoFallback)];
    return switch (v.patientState) {
      PatientState.absent => [
        summary,
        InlineMessage(l.videoLimits, tone: Tone.warning),
        Text(l.videoRequirements),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const EmergencyScreen())),
          icon: const Icon(Icons.emergency_outlined, color: AfyaColors.danger),
          label: Text(l.videoEmergencyHelp),
        ),
        CheckboxListTile(
          value: _understood,
          onChanged: (value) => setState(() => _understood = value ?? false),
          title: Text(l.videoUnderstand),
          controlAffinity: ListTileControlAffinity.leading,
        ),
        CheckboxListTile(
          value: _inTanzania,
          onChanged: (value) => setState(() => _inTanzania = value ?? false),
          title: Text(l.videoInTanzania),
          controlAffinity: ListTileControlAffinity.leading,
        ),
        BusyButton(
          label: l.videoEnterWaitingRoom,
          busy: _busy,
          onPressed: _understood && _inTanzania ? () => _step(() => _repository.enterWaitingRoom(v.id)) : null,
        ),
      ],
      PatientState.waiting => [summary, InlineMessage(l.videoWaiting(v.providerName), tone: Tone.info), Text(l.videoFallback)],
      PatientState.admitted => [
        summary,
        InlineMessage(l.videoAdmitted, tone: Tone.info),
        ..._joinButton(l),
        Text(l.videoFallback),
      ],
      PatientState.unknown => [summary, InlineMessage(l.errUnexpected)],
    };
  }

  List<Widget> _provider(AppLocalizations l, VideoVisit v) => [
    SoftCard(
      child: Column(
        children: [
          DetailRow(icon: Icons.badge_outlined, label: l.labelPatientRef, value: v.patientPublicId),
          if (v.patientRelationship != null)
            DetailRow(icon: Icons.family_restroom, label: l.videoDependant, value: l.videoGuardianJoins),
          DetailRow(icon: Icons.schedule, label: l.labelTime, value: Fmt.dayAndTime(context, v.startsAt)),
        ],
      ),
    ),
    InlineMessage(
      switch (v.patientState) {
        PatientState.waiting => l.videoPatientWaiting,
        PatientState.admitted => l.videoPatientAdmitted,
        _ => l.videoPatientAbsent,
      },
      tone: v.patientState == PatientState.waiting ? Tone.warning : Tone.info,
    ),
    if (v.patientState == PatientState.waiting)
      BusyButton(label: l.videoAdmit, busy: _busy, onPressed: () => _step(() => _repository.admit(v.id))),
    if (_inCall) ..._call(l) else ..._joinButton(l),
    OutlinedButton(onPressed: _busy ? null : _notes, child: Text(l.videoNotes)),
    if (v.patientState != PatientState.absent)
      OutlinedButton(onPressed: _busy ? null : () => _step(() => _repository.remove(v.id)), child: Text(l.videoRemove)),
    TextButton(onPressed: _busy ? null : _endVisit, child: Text(l.videoEndVisit)),
  ];

  List<Widget> _joinButton(AppLocalizations l) => _engine.available
      ? [BusyButton(label: l.videoJoin, busy: _busy, onPressed: _join)]
      : [InlineMessage(l.videoUnavailable, tone: Tone.warning)];

  List<Widget> _call(AppLocalizations l) => [
    SizedBox(
      height: 320,
      child: ColoredBox(
        color: Colors.black,
        child: Stack(
          children: [
            Positioned.fill(
              child: _otherPresent
                  ? _engine.remoteView()
                  : Center(child: Text(l.videoOtherNotHere, style: const TextStyle(color: Colors.white))),
            ),
            if (_camera) Positioned(right: 8, bottom: 8, width: 96, height: 128, child: _engine.localView()),
          ],
        ),
      ),
    ),
    Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        IconButton.filledTonal(
          tooltip: _microphone ? l.videoMicOff : l.videoMicOn,
          icon: Icon(_microphone ? Icons.mic : Icons.mic_off),
          onPressed: () async {
            setState(() => _microphone = !_microphone);
            await _engine.setMicrophone(_microphone);
          },
        ),
        IconButton.filledTonal(
          tooltip: _camera ? l.videoCameraOff : l.videoCameraOn,
          icon: Icon(_camera ? Icons.videocam : Icons.videocam_off),
          onPressed: () async {
            setState(() => _camera = !_camera);
            await _engine.setCamera(_camera);
          },
        ),
        IconButton.filled(tooltip: l.videoLeave, icon: const Icon(Icons.call_end), onPressed: _leaveCall),
      ],
    ),
    Text(l.videoNoRecording),
  ];
}

/// How the visit ended. A completed or referred visit needs the clinician to say they checked who they spoke to.
class _EndDialog extends StatefulWidget {
  const _EndDialog();

  @override
  State<_EndDialog> createState() => _EndDialogState();
}

class _EndDialogState extends State<_EndDialog> {
  String? _outcome;
  bool _identity = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final needsIdentity = _outcome == 'COMPLETED' || _outcome == 'NEEDS_IN_PERSON';
    final outcomes = {
      'COMPLETED': l.videoOutcomeCompleted,
      'NEEDS_IN_PERSON': l.videoOutcomeInPerson,
      'TECHNICAL_FAILURE': l.videoOutcomeTechnical,
      'NOT_HELD': l.videoOutcomeNotHeld,
    };
    return AlertDialog(
      title: Text(l.videoEndVisit),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioGroup<String>(
              groupValue: _outcome,
              onChanged: (value) => setState(() => _outcome = value),
              child: Column(
                children: [
                  for (final entry in outcomes.entries) RadioListTile<String>(value: entry.key, title: Text(entry.value)),
                ],
              ),
            ),
            if (needsIdentity)
              CheckboxListTile(
                value: _identity,
                onChanged: (value) => setState(() => _identity = value ?? false),
                title: Text(l.videoIdentityChecked),
                controlAffinity: ListTileControlAffinity.leading,
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.back)),
        FilledButton(
          onPressed: _outcome == null || (needsIdentity && !_identity)
              ? null
              : () => Navigator.pop(context, (_outcome!, needsIdentity && _identity)),
          child: Text(l.confirm),
        ),
      ],
    );
  }
}
