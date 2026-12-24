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
import '../../../patient/follow_up/presentation/follow_up_providers.dart';
import '../../../patient/follow_up/presentation/follow_up_screen.dart' show AnswerList;

/// One follow-up as its clinician sees it: the questions with their warning levels, the answers, and the review.
class ProviderFollowUpScreen extends ConsumerStatefulWidget {
  const ProviderFollowUpScreen({super.key, required this.followUpId});

  final String followUpId;

  @override
  ConsumerState<ProviderFollowUpScreen> createState() => _ProviderFollowUpScreenState();
}

class _ProviderFollowUpScreenState extends ConsumerState<ProviderFollowUpScreen> {
  final _note = TextEditingController();
  ReviewAction? _action;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _reload() => ref.invalidate(followUpProvider(widget.followUpId));

  Future<void> _run(Future<void> Function() call, String done) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await call();
      _reload();
      messenger.showSnackBar(SnackBar(content: Text(done)));
    } catch (e) {
      if (mounted) setState(() => _error = failureMessage(l, e, ruleViolation: l.fuRuleNow, conflict: l.fuRuleNow));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _review() async {
    final l = AppLocalizations.of(context);
    final action = _action;
    if (_busy || action == null) return;
    final ok = await confirmAction(
      context,
      title: l.fuReviewTitle,
      body: l.fuReviewConfirm(action.label(l)),
      action: l.fuReviewSave,
    );
    if (!ok || !mounted) return;
    await _run(
      () => ref.read(followUpRepositoryProvider).review(widget.followUpId, action: action, note: _note.text.trim()),
      l.fuReviewSaved,
    );
  }

  Future<void> _cancel() async {
    final l = AppLocalizations.of(context);
    if (_busy) return;
    final ok = await confirmAction(context, title: l.fuCancelTitle, body: l.fuCancelBody, action: l.fuCancelFollowUp);
    if (!ok || !mounted) return;
    await _run(() => ref.read(followUpRepositoryProvider).cancel(widget.followUpId), l.fuStatusCancelled);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(followUpProvider(widget.followUpId));
    return Scaffold(
      appBar: AppBar(title: Text(l.fuTitle)),
      body: AsyncBody<FollowUp>(
        value: value,
        onRetry: _reload,
        data: (f) => ListView(
          padding: const EdgeInsets.all(AfyaSpacing.screen),
          children: [
            if (f.redFlag) ...[InlineMessage(l.fuWarningBanner), const SizedBox(height: AfyaSpacing.s)],
            GradientHeaderCard(
              leading: const CircleIcon(Icons.event_repeat, size: 44, background: Colors.white),
              title: f.episodeTitle,
              subtitle: l.patientReference(f.patientReference),
              trailing: StatusChip(label: f.status.label(l), tone: f.status.tone()),
            ),
            const SizedBox(height: AfyaSpacing.s),
            Text(f.respondedAt == null
                ? l.fuAnswerBy(Fmt.dayAndTime(context, f.answerBy))
                : l.fuSentOn(Fmt.dayAndTime(context, f.respondedAt!))),
            SectionHeader(f.respondedAt == null ? l.fuQuestions : l.fuYourAnswers),
            AnswerList(followUp: f, showThresholds: true),
            ..._reviewSection(l, f),
            if (_error != null) ...[const SizedBox(height: AfyaSpacing.s), InlineMessage(_error!)],
            if (f.status.canCancel) ...[
              const SizedBox(height: AfyaSpacing.m),
              BusyButton(label: l.fuCancelFollowUp, busy: _busy, destructive: true, onPressed: _cancel),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _reviewSection(AppLocalizations l, FollowUp f) {
    final review = f.review;
    if (review != null) {
      return [
        SectionHeader(l.fuReviewTitle),
        SoftCard(
          child: Column(
            children: [
              DetailRow(
                icon: Icons.task_alt,
                label: Fmt.dayAndTime(context, review.reviewedAt),
                value: review.action.label(l),
              ),
              if (review.note != null) DetailRow(icon: Icons.notes_outlined, label: l.fuReviewNote, value: review.note!),
            ],
          ),
        ),
      ];
    }
    if (f.respondedAt == null || f.status == FollowUpStatus.cancelled) return const [];
    return [
      SectionHeader(l.fuReviewTitle),
      RadioGroup<ReviewAction>(
        groupValue: _action,
        onChanged: (v) => setState(() => _action = v),
        child: Column(
          children: [
            for (final a in ReviewAction.sendable)
              RadioListTile<ReviewAction>(contentPadding: EdgeInsets.zero, value: a, title: Text(a.label(l))),
          ],
        ),
      ),
      PrivateTextField(controller: _note, label: l.fuReviewNote, helper: l.fuReviewNoteHelp, maxLength: 500, maxLines: 3),
      const SizedBox(height: AfyaSpacing.m),
      BusyButton(label: l.fuReviewSave, busy: _busy, onPressed: _action == null ? null : _review),
    ];
  }
}
