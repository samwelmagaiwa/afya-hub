import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/constants/idempotency.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/models/account_models.dart';
import '../../../../shared/models/api_enums.dart';
import '../../../../shared/services/formatters.dart';
import '../../../../shared/services/labels.dart';
import '../../../../shared/services/validators.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/form_widgets.dart';
import '../../../../shared/widgets/state_views.dart';
import 'profile_providers.dart';

/// The children and wards the person books for (design 21 "Dependants"). The list never shows a name or birth
/// date: the API returns neither. The server checks that the person may act for each of them.
class DependantsScreen extends ConsumerWidget {
  const DependantsScreen({super.key});

  /// Read only when asked: the server records each read. The name and date are held in the dialog and nowhere else.
  Future<void> _showIdentity(BuildContext context, WidgetRef ref, Dependant d) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final identity = await ref.read(accountRepositoryProvider).dependantIdentity(d.id);
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l.depIdentityTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LabeledValue(label: l.fieldLegalName, value: identity.legalName),
              LabeledValue(label: l.fieldDateOfBirth, value: Fmt.dateString(context, identity.dateOfBirth)),
            ],
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(l.close))],
        ),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(failureMessage(l, e))));
    }
  }

  Future<void> _remove(BuildContext context, WidgetRef ref, Dependant d) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.dependantRemoveTitle),
        content: Text(l.dependantRemoveBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.back)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.dependantRemoveYes)),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(accountRepositoryProvider).removeDependant(d.id);
      ref.invalidate(dependantsProvider);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(failureMessage(l, e))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(dependantsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.dependantsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final added = await Navigator.of(
            context,
          ).push<bool>(MaterialPageRoute(builder: (_) => const AddDependantScreen()));
          if (added == true) ref.invalidate(dependantsProvider);
        },
        icon: const Icon(Icons.add),
        label: Text(l.dependantAdd),
      ),
      body: AsyncBody<List<Dependant>>(
        value: value,
        onRetry: () => ref.invalidate(dependantsProvider),
        data: (items) {
          if (items.isEmpty) {
            return EmptyView(
              icon: Icons.family_restroom,
              title: l.dependantsEmptyTitle,
              message: l.dependantsEmptyBody,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(AfyaSpacing.screen, AfyaSpacing.screen, AfyaSpacing.screen, 96),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: AfyaSpacing.s),
            itemBuilder: (context, i) {
              final d = items[i];
              return SoftCard(
                padding: const EdgeInsets.fromLTRB(AfyaSpacing.m, AfyaSpacing.m, AfyaSpacing.s, AfyaSpacing.m),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const CircleIcon(Icons.child_care, size: 48),
                    const SizedBox(width: AfyaSpacing.m),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            d.relationship.label(l),
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(d.patientId, style: Theme.of(context).textTheme.bodyMedium),
                          Text(
                            l.dependantValidUntil(Fmt.dateString(context, d.validUntil)),
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AfyaColors.inkHint),
                          ),
                          const SizedBox(height: AfyaSpacing.s),
                          StatusChip(
                            label: d.inForce ? l.dependantInForce : l.dependantExpired,
                            tone: d.inForce ? Tone.success : Tone.neutral,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: l.depIdentityAction,
                      icon: const Icon(Icons.visibility_outlined, color: AfyaColors.inkSoft),
                      onPressed: () => _showIdentity(context, ref, d),
                    ),
                    IconButton(
                      tooltip: l.dependantRemoveTitle,
                      icon: const Icon(Icons.delete_outline, color: AfyaColors.danger),
                      onPressed: () => _remove(context, ref, d),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class AddDependantScreen extends ConsumerStatefulWidget {
  const AddDependantScreen({super.key});

  @override
  ConsumerState<AddDependantScreen> createState() => _AddDependantScreenState();
}

class _AddDependantScreenState extends ConsumerState<AddDependantScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _keys = IdempotencyKeys();
  DateTime? _birth;
  Relationship _relationship = Relationship.child;
  bool _showErrors = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    setState(() => _showErrors = true);
    final birthOk = _birth != null && Validators.birthDate(_birth!, youngerThanYears: 18);
    if (!(_form.currentState?.validate() ?? false) || !birthOk) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final dob = Fmt.apiDate(_birth!);
      final key = _keys.forRequest('${_name.text.trim()}|$dob|${_relationship.wire}');
      await ref
          .read(accountRepositoryProvider)
          .addDependant(
            legalName: _name.text.trim(),
            dateOfBirth: dob,
            relationship: _relationship,
            idempotencyKey: key,
          );
      _keys.reset();
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = failureMessage(l, e, conflict: l.dependantConflict, ruleViolation: l.dependantRule);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final now = DateTime.now();
    return Scaffold(
      appBar: AppBar(title: Text(l.dependantAdd)),
      body: SafeArea(
        child: Form(
          key: _form,
          autovalidateMode: _showErrors ? AutovalidateMode.always : AutovalidateMode.disabled,
          child: ListView(
            padding: const EdgeInsets.all(AfyaSpacing.screen),
            children: [
              SoftCard(
                color: AfyaColors.tint,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const CircleIcon(Icons.family_restroom, size: 44, background: Colors.white),
                    const SizedBox(width: AfyaSpacing.m),
                    Expanded(child: Text(l.dependantAddIntro)),
                  ],
                ),
              ),
              const SizedBox(height: AfyaSpacing.l),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(labelText: l.fieldDependantName),
                validator: (v) => Validators.legalName(v ?? '') ? null : l.invalidName,
              ),
              const SizedBox(height: AfyaSpacing.m),
              DateField(
                label: l.fieldDateOfBirth,
                value: _birth,
                firstDate: DateTime(now.year - 18, now.month, now.day),
                lastDate: now.subtract(const Duration(days: 1)),
                initialDate: DateTime(now.year - 5, 1, 1),
                errorText: _showErrors && (_birth == null || !Validators.birthDate(_birth!, youngerThanYears: 18))
                    ? l.invalidDependantBirthDate
                    : null,
                onChanged: (d) => setState(() => _birth = d),
              ),
              const SizedBox(height: AfyaSpacing.m),
              ChoiceField<Relationship>(
                label: l.fieldRelationship,
                value: _relationship,
                items: const [Relationship.child, Relationship.ward],
                labelOf: (r) => r.label(l),
                onChanged: (r) => setState(() => _relationship = r),
              ),
              if (_error != null) ...[const SizedBox(height: AfyaSpacing.m), InlineMessage(_error!)],
              const SizedBox(height: AfyaSpacing.l),
              BusyButton(label: l.dependantAddSubmit, busy: _busy, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}
