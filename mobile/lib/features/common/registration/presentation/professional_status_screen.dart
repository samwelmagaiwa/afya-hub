import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/models/registration_models.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/language_switch.dart';
import '../../../../shared/widgets/state_views.dart';
import 'facility_registration_screen.dart';
import 'professional_registration_screen.dart';

/// The state of the person's professional application: pending, more information needed, verified, and so on.
/// The words are the app's own translations chosen by the status, never the server's English label.
/// [standalone] is the whole screen of a professional who is not yet verified (no patient area behind it).
class ProfessionalStatusScreen extends ConsumerWidget {
  const ProfessionalStatusScreen({super.key, this.standalone = false});

  final bool standalone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(myProfessionalProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.proStatusTitle),
        automaticallyImplyLeading: !standalone,
        // Opened as the home screen there is no previous screen, so the language can be changed here.
        actions: standalone
            ? const [
                Padding(
                  padding: EdgeInsets.only(right: AfyaSpacing.screen),
                  child: LanguageSwitch(),
                ),
              ]
            : null,
      ),
      body: AsyncBody<Professional?>(
        value: value,
        onRetry: () => ref.invalidate(myProfessionalProvider),
        data: (p) {
          if (p == null) {
            return EmptyView(
              icon: Icons.badge_outlined,
              title: l.proNoApplicationTitle,
              action: FilledButton(
                onPressed: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute<void>(builder: (_) => const ProfessionalRegistrationScreen())),
                child: Text(l.professionalTitle),
              ),
            );
          }
          return _Body(professional: p, standalone: standalone);
        },
      ),
    );
  }
}

class _Body extends ConsumerStatefulWidget {
  const _Body({required this.professional, required this.standalone});

  final Professional professional;
  final bool standalone;

  @override
  ConsumerState<_Body> createState() => _BodyState();
}

class _BodyState extends ConsumerState<_Body> {
  final _summary = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _summary.dispose();
    super.dispose();
  }

  Future<void> _resubmit() async {
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(registrationRepositoryProvider).resubmit(qualificationSummary: _summary.text.trim());
      ref.invalidate(myProfessionalProvider);
      ref.invalidate(accountContextProvider);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = failureMessage(l, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = widget.professional;
    final theme = Theme.of(context);
    final explanation = switch (p.status) {
      ProfessionalStatus.submitted || ProfessionalStatus.unknown => l.proExplainSubmitted,
      ProfessionalStatus.infoRequested => l.proExplainInfo,
      ProfessionalStatus.verified => p.bookable ? l.proExplainVerified : l.proExplainNotBookable,
      ProfessionalStatus.rejected => l.proExplainRejected,
      ProfessionalStatus.suspended => l.proExplainSuspended,
    };
    return ListView(
      padding: const EdgeInsets.all(AfyaSpacing.screen),
      children: [
        GradientHeaderCard(
          leading: Container(
            padding: const EdgeInsets.all(3),
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: InitialsAvatar(name: p.displayName, radius: 20),
          ),
          title: p.displayName,
          subtitle: p.profession.label(l),
          trailing: StatusChip(label: p.status.label(l), tone: p.status.tone),
        ),
        const SizedBox(height: AfyaSpacing.m),
        SoftCard(
          color: AfyaColors.tint,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CircleIcon(Icons.info_outline, size: 44, background: Colors.white),
              const SizedBox(width: AfyaSpacing.m),
              Expanded(child: Text(explanation, style: theme.textTheme.bodyLarge)),
            ],
          ),
        ),
        const SizedBox(height: AfyaSpacing.m),
        SoftCard(
          child: Column(
            children: [
              DetailRow(
                icon: Icons.badge_outlined,
                label: l.fieldRegistrationNumber,
                value: p.registrationNumberMasked,
              ),
              DetailRow(icon: Icons.public, label: l.fieldJurisdiction, value: p.jurisdiction.label(l)),
            ],
          ),
        ),
        if (p.status == ProfessionalStatus.infoRequested) ...[
          const SizedBox(height: AfyaSpacing.m),
          TextField(
            controller: _summary,
            maxLines: 4,
            maxLength: 500,
            decoration: InputDecoration(labelText: l.fieldQualification),
          ),
          if (_error != null) InlineMessage(_error!),
          const SizedBox(height: AfyaSpacing.s),
          BusyButton(label: l.proResubmit, busy: _busy, onPressed: _resubmit),
        ],
        if (widget.standalone) ...[
          const SizedBox(height: AfyaSpacing.l),
          OutlinedButton(
            onPressed: () =>
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const FacilityRegistrationScreen())),
            child: Text(l.roleAsFacility),
          ),
          const SizedBox(height: AfyaSpacing.s),
          TextButton(onPressed: () => ref.read(sessionManagerProvider).signOut(), child: Text(l.signOut)),
        ],
      ],
    );
  }
}
