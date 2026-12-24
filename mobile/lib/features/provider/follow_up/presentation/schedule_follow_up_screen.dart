import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/constants/idempotency.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/follow_up_models.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/private_text_field.dart';

/// Days ahead a follow-up can be planned from the phone; the server allows an hour to 180 days.
const followUpDayChoices = [1, 3, 7, 14, 30, 90];

const _maxQuestions = 10;

class _Question {
  final text = TextEditingController();
  QuestionType type = QuestionType.yesNo;
  String? flagOn;
  int? flagAtLeast;

  QuestionDraft draft() =>
      QuestionDraft(text: text.text.trim(), type: type, redFlagOn: flagOn, redFlagAtLeast: flagAtLeast);
}

/// Plans one follow-up: when to ask and what. A warning level is the clinician's choice; the server, not the phone,
/// compares answers with it.
class ScheduleFollowUpScreen extends ConsumerStatefulWidget {
  const ScheduleFollowUpScreen({super.key, required this.episodeId});

  final String episodeId;

  @override
  ConsumerState<ScheduleFollowUpScreen> createState() => _ScheduleFollowUpScreenState();
}

class _ScheduleFollowUpScreenState extends ConsumerState<ScheduleFollowUpScreen> {
  final _keys = IdempotencyKeys();
  final _questions = [_Question()];
  int _days = 3;
  bool _busy = false;
  String? _error;

  /// Fixed for one intent, so a retry sends the same body with the same key.
  DateTime? _dueAt;
  String? _sentKey;

  @override
  void dispose() {
    for (final q in _questions) {
      q.text.dispose();
    }
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final drafts = [for (final q in _questions) q.draft()];
    if (drafts.any((q) => q.text.length < 3)) {
      setState(() => _error = l.fuQuestionsInvalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final fingerprint = '$_days|${drafts.map((q) => q.toJson()).toList()}';
    final key = _keys.forRequest(fingerprint);
    if (_sentKey != key) {
      _sentKey = key;
      _dueAt = DateTime.now().toUtc().add(Duration(days: _days));
    }
    try {
      await ref
          .read(followUpRepositoryProvider)
          .schedule(widget.episodeId, dueAt: _dueAt!, questions: drafts, idempotencyKey: key);
      messenger.showSnackBar(SnackBar(content: Text(l.fuScheduled)));
      navigator.pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = failureMessage(l, e, ruleViolation: l.fuScheduleRule));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.fuScheduleTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AfyaSpacing.screen),
        children: [
          SectionHeader(l.fuWhen),
          Wrap(
            spacing: AfyaSpacing.s,
            children: [
              for (final d in followUpDayChoices)
                ChoiceChip(label: Text(l.fuDays(d)), selected: _days == d, onSelected: (_) => setState(() => _days = d)),
            ],
          ),
          SectionHeader(l.fuQuestions),
          for (var i = 0; i < _questions.length; i++) _questionCard(l, i),
          if (_questions.length < _maxQuestions)
            OutlinedButton.icon(
              onPressed: () => setState(() => _questions.add(_Question())),
              icon: const Icon(Icons.add),
              label: Text(l.fuAddQuestion),
            ),
          const SizedBox(height: AfyaSpacing.m),
          if (_error != null) ...[InlineMessage(_error!), const SizedBox(height: AfyaSpacing.s)],
          BusyButton(label: l.fuScheduleAction, busy: _busy, onPressed: _send),
        ],
      ),
    );
  }

  Widget _questionCard(AppLocalizations l, int i) {
    final q = _questions[i];
    return Padding(
      key: ObjectKey(q),
      padding: const EdgeInsets.only(bottom: AfyaSpacing.s + 4),
      child: SoftCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(l.fuQuestionN('${i + 1}'), style: Theme.of(context).textTheme.titleSmall),
                ),
                if (_questions.length > 1)
                  IconButton(
                    tooltip: l.fuRemoveQuestion,
                    onPressed: () {
                      setState(() => _questions.removeAt(i));
                      WidgetsBinding.instance.addPostFrameCallback((_) => q.text.dispose());
                    },
                    icon: const Icon(Icons.delete_outline),
                  ),
              ],
            ),
            PrivateTextField(controller: q.text, label: l.fuQuestionText, maxLength: 200, maxLines: 2),
            const SizedBox(height: AfyaSpacing.s),
            Wrap(
              spacing: AfyaSpacing.s,
              children: [
                for (final t in QuestionType.sendable)
                  ChoiceChip(
                    label: Text(t.label(l)),
                    selected: q.type == t,
                    onSelected: (_) => setState(() {
                      q.type = t;
                      q.flagOn = null;
                      q.flagAtLeast = null;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: AfyaSpacing.s),
            if (q.type == QuestionType.yesNo)
              DropdownButtonFormField<String?>(
                initialValue: q.flagOn,
                isExpanded: true,
                decoration: InputDecoration(labelText: l.fuFlagOn),
                items: [
                  DropdownMenuItem(value: null, child: Text(l.fuFlagNone)),
                  DropdownMenuItem(value: 'YES', child: Text(l.fuYes)),
                  DropdownMenuItem(value: 'NO', child: Text(l.fuNo)),
                ],
                onChanged: (v) => q.flagOn = v,
              ),
            if (q.type == QuestionType.scale)
              DropdownButtonFormField<int?>(
                initialValue: q.flagAtLeast,
                isExpanded: true,
                decoration: InputDecoration(labelText: l.fuFlagAtLeast),
                items: [
                  DropdownMenuItem(value: null, child: Text(l.fuFlagNone)),
                  for (var n = 0; n <= 10; n++) DropdownMenuItem(value: n, child: Text('$n')),
                ],
                onChanged: (v) => q.flagAtLeast = v,
              ),
            if (q.type == QuestionType.shortText) Text(l.fuFlagHint, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
