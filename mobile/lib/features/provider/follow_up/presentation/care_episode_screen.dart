import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/follow_up_models.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/private_text_field.dart';
import '../../../../shared/widgets/state_views.dart';
import 'follow_up_provider_data.dart';
import 'provider_follow_up_screen.dart';
import 'schedule_follow_up_screen.dart';

/// The follow-up plan of one consultation: start it, plan follow-ups, close it. The server allows only the clinician
/// responsible for the consultation.
class CareEpisodeScreen extends ConsumerStatefulWidget {
  const CareEpisodeScreen({super.key, required this.encounterId});

  final String encounterId;

  @override
  ConsumerState<CareEpisodeScreen> createState() => _CareEpisodeScreenState();
}

class _CareEpisodeScreenState extends ConsumerState<CareEpisodeScreen> {
  final _title = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _reload() => ref.invalidate(encounterEpisodeProvider(widget.encounterId));

  Future<void> _open() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final title = _title.text.trim();
    if (title.length < 3) {
      setState(() => _error = l.fuEpisodeTooShort);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(followUpRepositoryProvider).openEpisode(widget.encounterId, title);
      _title.clear();
      _reload();
    } catch (e) {
      if (mounted) setState(() => _error = failureMessage(l, e, conflict: l.fuEpisodeConflict));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _close(CareEpisode episode) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await confirmAction(context, title: l.fuCloseTitle, body: l.fuCloseBody, action: l.fuClose);
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(followUpRepositoryProvider).closeEpisode(episode.id);
      _reload();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(failureMessage(l, e, ruleViolation: l.fuRuleNow))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(encounterEpisodeProvider(widget.encounterId));
    return Scaffold(
      appBar: AppBar(title: Text(l.fuPlanOpen)),
      body: AsyncBody<CareEpisode?>(
        value: value,
        onRetry: _reload,
        data: (episode) => ListView(
          padding: const EdgeInsets.all(AfyaSpacing.screen),
          children: episode == null ? _start(l) : _plan(l, episode),
        ),
      ),
    );
  }

  List<Widget> _start(AppLocalizations l) => [
    InlineMessage(l.fuPlanStartBody, tone: Tone.info),
    const SizedBox(height: AfyaSpacing.m),
    PrivateTextField(controller: _title, label: l.fuEpisodeTitleLabel, helper: l.fuEpisodeTitleHelp, maxLength: 100),
    if (_error != null) ...[const SizedBox(height: AfyaSpacing.s), InlineMessage(_error!)],
    const SizedBox(height: AfyaSpacing.m),
    BusyButton(label: l.fuEpisodeStart, busy: _busy, onPressed: _open),
  ];

  List<Widget> _plan(AppLocalizations l, CareEpisode episode) => [
    GradientHeaderCard(
      leading: const CircleIcon(Icons.event_repeat, size: 44, background: Colors.white),
      title: episode.title,
      subtitle: l.patientReference(episode.patientReference),
      trailing: StatusChip(
        label: episode.open ? l.fuEpisodeOpen : l.fuEpisodeClosed,
        tone: episode.open ? Tone.info : Tone.neutral,
      ),
    ),
    SectionHeader(l.fuScheduleTitle),
    if (episode.followUps.isEmpty) Text(l.fuNoneInPlan),
    for (final f in episode.followUps)
      FollowUpTile(
        followUp: f,
        title: Fmt.dayAndTime(context, f.dueAt),
        subtitle: f.status.label(l),
        onReturn: _reload,
      ),
    if (episode.open) ...[
      const SizedBox(height: AfyaSpacing.m),
      FilledButton.icon(
        onPressed: () async {
          final done = await Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => ScheduleFollowUpScreen(episodeId: episode.id)),
          );
          if (done == true) _reload();
        },
        icon: const Icon(Icons.add),
        label: Text(l.fuScheduleAction),
      ),
      const SizedBox(height: AfyaSpacing.s),
      BusyButton(label: l.fuClose, busy: _busy, destructive: true, onPressed: () => _close(episode)),
    ],
  ];
}

/// One follow-up in a clinician's list; a flagged answer is red and says so in words.
class FollowUpTile extends StatelessWidget {
  const FollowUpTile({super.key, required this.followUp, required this.title, required this.subtitle, this.onReturn});

  final FollowUp followUp;
  final String title;
  final String subtitle;
  final VoidCallback? onReturn;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return CardTile(
      leading: CircleIcon(
        followUp.redFlag ? Icons.warning_amber_rounded : Icons.event_repeat,
        size: 44,
        background: followUp.redFlag ? AfyaColors.dangerTint : Colors.white,
        color: followUp.redFlag ? AfyaColors.danger : AfyaColors.primary,
      ),
      title: title,
      subtitle: subtitle,
      trailing: StatusChip(label: followUp.status.label(l), tone: followUp.status.tone()),
      onTap: () async {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => ProviderFollowUpScreen(followUpId: followUp.id)),
        );
        onReturn?.call();
      },
    );
  }
}
