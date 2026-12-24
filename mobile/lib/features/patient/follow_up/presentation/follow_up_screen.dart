import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/follow_up_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/private_text_field.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../common/emergency/presentation/emergency_screen.dart';
import 'follow_up_providers.dart';

/// One follow-up for the patient. The server says whether it can be answered and whether the emergency guidance must be
/// shown; the phone judges neither.
class FollowUpScreen extends ConsumerWidget {
  const FollowUpScreen({super.key, required this.followUpId});

  final String followUpId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(followUpProvider(followUpId));
    return Scaffold(
      appBar: AppBar(title: Text(l.fuTitle)),
      body: AsyncBody<FollowUp>(
        value: value,
        onRetry: () => ref.invalidate(followUpProvider(followUpId)),
        data: (f) => ListView(
          padding: const EdgeInsets.all(AfyaSpacing.screen),
          children: [
            if (f.showEmergencyGuidance) ...[const EmergencyWarningCard(), const SizedBox(height: AfyaSpacing.m)],
            GradientHeaderCard(
              leading: const CircleIcon(Icons.event_repeat, size: 44, background: Colors.white),
              title: f.episodeTitle,
              subtitle: Fmt.day(context, f.dueAt),
              trailing: StatusChip(label: f.status.label(l, forPatient: true), tone: f.status.tone(forPatient: true)),
            ),
            const SizedBox(height: AfyaSpacing.m),
            ..._body(context, l, f),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context, AppLocalizations l, FollowUp f) {
    switch (f.status) {
      case FollowUpStatus.scheduled:
        return [InlineMessage(l.fuNotYet(Fmt.dayAndTime(context, f.dueAt)), tone: Tone.info)];
      case FollowUpStatus.due:
        return [_AnswerForm(followUp: f)];
      case FollowUpStatus.missed:
        return [InlineMessage(l.fuMissedBody, tone: Tone.warning)];
      case FollowUpStatus.cancelled:
        return [InlineMessage(l.fuCancelledBody, tone: Tone.info)];
      case FollowUpStatus.responded || FollowUpStatus.needsReview || FollowUpStatus.reviewed:
        final review = f.review;
        return [
          if (review != null)
            InlineMessage(l.fuReviewedByClinician(review.action.label(l)), tone: Tone.success)
          else
            InlineMessage(l.fuAwaitingReview, tone: Tone.info),
          if (f.respondedAt != null) ...[
            const SizedBox(height: AfyaSpacing.s),
            Text(l.fuSentOn(Fmt.dayAndTime(context, f.respondedAt!))),
          ],
          SectionHeader(l.fuYourAnswers),
          AnswerList(followUp: f),
        ];
      case FollowUpStatus.unknown:
        return const [];
    }
  }
}

/// Shown when the server says an answer crossed a warning level. Red, first on the screen, and one tap from the
/// emergency guidance.
class EmergencyWarningCard extends StatelessWidget {
  const EmergencyWarningCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Semantics(
      liveRegion: true,
      child: SoftCard(
        color: AfyaColors.dangerTint,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const CircleIcon(Icons.emergency_outlined, size: 48, background: Colors.white, color: AfyaColors.danger),
                const SizedBox(width: AfyaSpacing.m),
                Expanded(
                  child: Text(l.fuEmergencyTitle, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                ),
              ],
            ),
            const SizedBox(height: AfyaSpacing.s),
            Text(l.fuEmergencyBody, style: theme.textTheme.bodyLarge),
            const SizedBox(height: AfyaSpacing.m),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: AfyaColors.danger, foregroundColor: Colors.white),
              onPressed: () =>
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const EmergencyScreen())),
              icon: const Icon(Icons.phone_in_talk_outlined),
              label: Text(l.fuEmergencyButton),
            ),
          ],
        ),
      ),
    );
  }
}

/// Questions with their answers, as sent. Used by both sides; [showThresholds] is for the clinician only.
class AnswerList extends StatelessWidget {
  const AnswerList({super.key, required this.followUp, this.showThresholds = false});

  final FollowUp followUp;
  final bool showThresholds;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final answers = {for (final a in followUp.answers ?? const <FollowUpAnswer>[]) a.questionId: a.value};
    String shown(FollowUpQuestion q) {
      final value = answers[q.id];
      if (value == null || value.isEmpty) return '—';
      if (q.type == QuestionType.yesNo) return value == 'YES' ? l.fuYes : l.fuNo;
      return value;
    }

    String? threshold(FollowUpQuestion q) {
      if (!showThresholds) return null;
      if (q.redFlagOn != null) return l.fuFlagLineValue(q.redFlagOn == 'YES' ? l.fuYes : l.fuNo);
      if (q.redFlagAtLeast != null) return l.fuFlagLineValue('≥ ${q.redFlagAtLeast}');
      return null;
    }

    return Column(
      children: [
        for (final q in followUp.questions)
          Padding(
            padding: const EdgeInsets.only(bottom: AfyaSpacing.s),
            child: SoftCard(
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(q.text, style: theme.textTheme.bodyMedium?.copyWith(color: AfyaColors.inkSoft)),
                    const SizedBox(height: 4),
                    Text(shown(q), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                    if (threshold(q) case final line?) Text(line, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _AnswerForm extends ConsumerStatefulWidget {
  const _AnswerForm({required this.followUp});

  final FollowUp followUp;

  @override
  ConsumerState<_AnswerForm> createState() => _AnswerFormState();
}

class _AnswerFormState extends ConsumerState<_AnswerForm> {
  final _values = <String, String>{};
  bool _busy = false;
  String? _error;

  List<FollowUpQuestion> get _questions => widget.followUp.questions;

  Future<void> _send() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    // A written answer may be left empty, as the server allows; a choice must be made.
    final missing = _questions.any((q) => q.type != QuestionType.shortText && (_values[q.id] ?? '').isEmpty);
    if (missing) {
      setState(() => _error = l.fuAnswerAll);
      return;
    }
    final confirmed = await confirmAction(context, title: l.fuSendTitle, body: l.fuSendBody, action: l.fuSend);
    if (!confirmed || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final id = widget.followUp.id;
    try {
      await ref.read(followUpRepositoryProvider).answer(id, [
        for (final q in _questions) FollowUpAnswer(q.id, (_values[q.id] ?? '').trim()),
      ]);
      messenger.showSnackBar(SnackBar(content: Text(l.fuSent)));
      // The fresh read carries the server's word on the emergency warning.
      ref.invalidate(followUpProvider(id));
    } catch (e) {
      if (mounted) setState(() => _error = failureMessage(l, e, ruleViolation: l.fuRuleNow, conflict: l.fuRuleNow));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SoftCard(
          color: AfyaColors.dangerTint,
          child: Row(
            children: [
              Expanded(child: Text(l.fuUrgentLine)),
              TextButton(
                onPressed: () =>
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const EmergencyScreen())),
                child: Text(l.fuEmergencyButton),
              ),
            ],
          ),
        ),
        const SizedBox(height: AfyaSpacing.s),
        Text(l.fuAnswerBy(Fmt.dayAndTime(context, widget.followUp.answerBy))),
        const SizedBox(height: AfyaSpacing.m),
        for (final q in _questions)
          Padding(
            key: ValueKey(q.id),
            padding: const EdgeInsets.only(bottom: AfyaSpacing.s + 4),
            child: SoftCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(q.text, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: AfyaSpacing.s),
                  _input(l, q),
                ],
              ),
            ),
          ),
        if (_error != null) ...[InlineMessage(_error!), const SizedBox(height: AfyaSpacing.s)],
        BusyButton(label: l.fuSend, busy: _busy, onPressed: _send),
      ],
    );
  }

  Widget _input(AppLocalizations l, FollowUpQuestion q) {
    Widget choice(String value, String label) => ChoiceChip(
      label: Text(label),
      selected: _values[q.id] == value,
      onSelected: (_) => setState(() => _values[q.id] = value),
    );
    switch (q.type) {
      case QuestionType.yesNo:
        return Wrap(spacing: AfyaSpacing.s, children: [choice('YES', l.fuYes), choice('NO', l.fuNo)]);
      case QuestionType.scale:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(spacing: 6, runSpacing: 4, children: [for (var i = 0; i <= 10; i++) choice('$i', '$i')]),
            const SizedBox(height: 4),
            Text(l.fuScaleHint, style: Theme.of(context).textTheme.bodySmall),
          ],
        );
      case QuestionType.shortText || QuestionType.unknown:
        return PrivateTextField(
          label: l.fuTextLabel,
          maxLength: 300,
          maxLines: 3,
          onChanged: (v) => _values[q.id] = v,
        );
    }
  }
}
