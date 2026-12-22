import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';

/// Shown once, right after the patient record is created (UI specification 4.1, step 4). It shows the Patient ID, says it
/// is not a password and warns about sharing it. The ID is the public reference the server returned; nothing else about
/// the person is shown, kept or sent from here.
class PatientIdScreen extends StatelessWidget {
  const PatientIdScreen({super.key, required this.patientId});

  final String patientId;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.patientIdTitle),
        // The registration form is already submitted, so the arrow continues into the app.
        leading: BackButton(onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AfyaSpacing.screen),
          children: [
            Row(
              children: [
                const CircleIcon(
                  Icons.check_circle_outline,
                  size: 48,
                  background: AfyaColors.successTint,
                  color: AfyaColors.success,
                ),
                const SizedBox(width: AfyaSpacing.m),
                Expanded(
                  child: Text(
                    l.patientIdHeadline,
                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AfyaSpacing.m),
            Text(l.patientIdExplain, style: theme.textTheme.bodyLarge),
            const SizedBox(height: AfyaSpacing.m),
            SoftCard(
              color: AfyaColors.tint,
              padding: const EdgeInsets.fromLTRB(AfyaSpacing.m, AfyaSpacing.m, AfyaSpacing.xs, AfyaSpacing.m),
              child: Row(
                children: [
                  Expanded(
                    child: SelectableText(
                      patientId,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AfyaColors.primary,
                      ),
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: l.copy,
                    icon: const Icon(Icons.copy),
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      await Clipboard.setData(ClipboardData(text: patientId));
                      messenger.showSnackBar(SnackBar(content: Text(l.copied)));
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AfyaSpacing.m),
            InlineMessage(l.patientIdNotPassword, tone: Tone.info),
            const SizedBox(height: AfyaSpacing.s),
            Text(l.patientIdCaution, style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft)),
            const SizedBox(height: AfyaSpacing.l),
            FilledButton(
              onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
              child: Text(l.continueLabel),
            ),
          ],
        ),
      ),
    );
  }
}
