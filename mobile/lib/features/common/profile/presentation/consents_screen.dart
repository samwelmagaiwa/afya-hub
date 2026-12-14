import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/account_models.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/state_views.dart';
import 'profile_providers.dart';

/// Privacy choices (design 21 "Privacy"). Each purpose is granted or withdrawn on its own; the server keeps the
/// history. The privacy notice version sent comes from configuration.
class ConsentsScreen extends ConsumerStatefulWidget {
  const ConsentsScreen({super.key});

  @override
  ConsumerState<ConsentsScreen> createState() => _ConsentsScreenState();
}

class _ConsentsScreenState extends ConsumerState<ConsentsScreen> {
  final _busy = <ConsentPurpose>{};

  Future<void> _set(ConsentPurpose purpose, bool granted) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy.add(purpose));
    try {
      await ref.read(accountRepositoryProvider).setConsent(
            purpose: purpose,
            granted: granted,
            noticeVersion: ref.read(appConfigProvider).privacyNoticeVersion,
          );
      ref.invalidate(consentsProvider);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(failureMessage(l, e, ruleViolation: l.registerPatientRule))));
    } finally {
      if (mounted) setState(() => _busy.remove(purpose));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(consentsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.consentsTitle)),
      body: AsyncBody<List<Consent>>(
        value: value,
        onRetry: () => ref.invalidate(consentsProvider),
        data: (items) {
          ConsentStatus statusOf(ConsentPurpose p) =>
              items.where((c) => c.purpose == p).map((c) => c.status).firstOrNull ?? ConsentStatus.unknown;
          return ListView(
            padding: const EdgeInsets.all(AfyaSpacing.screen),
            children: [
              Text(l.consentsIntro),
              const SizedBox(height: AfyaSpacing.m),
              for (final purpose in const [ConsentPurpose.notifications, ConsentPurpose.serviceImprovement])
                Card(
                  child: SwitchListTile(
                    title: Text(purpose.label(l)),
                    subtitle: Text(statusOf(purpose).label(l)),
                    value: statusOf(purpose) == ConsentStatus.granted,
                    onChanged: _busy.contains(purpose) ? null : (v) => _set(purpose, v),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
