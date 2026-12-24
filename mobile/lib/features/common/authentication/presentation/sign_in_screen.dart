import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/errors/api_failure.dart';
import '../../../../core/security/phone_number.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/language_switch.dart';
import 'otp_failure_message.dart';
import 'otp_verification_screen.dart';

/// Sign-in (design one screen 2; the Mobile number / Afya Hub ID toggle, the `+255 |` field and REQUEST OTP of
/// design three).
///
/// Patients sign in with their mobile number and an SMS code: the number is checked here first (nothing is sent for
/// a bad one), then the API sends the code and the next screen takes it. Professionals and staff use the second tab,
/// which opens the identity provider's own page in the system browser, so their password and second factor never
/// pass through this app.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

enum _Method { phone, id }

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _phone = TextEditingController();
  _Method _method = _Method.phone;
  bool _busy = false;
  String? _error;
  String? _phoneError;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  String _problemText(AppLocalizations l, PhoneNumberProblem problem) => switch (problem) {
    PhoneNumberProblem.empty => l.otpPhoneEmpty,
    PhoneNumberProblem.notDigits => l.otpPhoneDigits,
    PhoneNumberProblem.wrongLength => l.otpPhoneLength,
    PhoneNumberProblem.wrongPrefix => l.otpPhonePrefix,
  };

  Future<void> _requestCode() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    final parsed = PhoneNumber.parse(_phone.text);
    final phone = parsed.number;
    if (phone == null) {
      // Nothing leaves the device for a number that cannot be a Tanzanian mobile.
      setState(() {
        _phoneError = _problemText(l, parsed.problem!);
        _error = null;
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _phoneError = null;
    });
    try {
      final challenge = await ref.read(phoneSignInRepositoryProvider).requestCode(phone);
      if (!mounted) return;
      setState(() => _busy = false);
      await navigator.push(
        MaterialPageRoute<void>(builder: (_) => OtpVerificationScreen(phone: phone, challenge: challenge)),
      );
    } on ApiFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = otpRequestFailureMessage(l, e);
      });
    }
  }

  Future<void> _signInWithBrowser() async {
    final l = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(sessionManagerProvider).signIn();
      // The gate now shows the signed-in area; remove this screen and the welcome screen above it.
      navigator.popUntil((route) => route.isFirst);
    } on ApiFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        // A cancelled sign-in is not an error worth shouting about.
        _error = e.kind == FailureKind.cancelled ? null : failureMessage(l, e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: AfyaSpacing.screen),
            child: LanguageSwitch(),
          ),
        ],
      ),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          const Positioned(left: 0, right: 0, bottom: 0, child: BrandWaves(height: 130)),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(AfyaSpacing.screen + 4),
              children: [
                const SizedBox(height: AfyaSpacing.xl),
                const Center(child: AfyaLogo(size: 56)),
                const SizedBox(height: AfyaSpacing.m),
                Text(l.signInTitle, textAlign: TextAlign.center, style: theme.textTheme.headlineMedium),
                const SizedBox(height: AfyaSpacing.xs),
                Text(
                  l.signInSubtitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(color: AfyaColors.inkSoft),
                ),
                const SizedBox(height: AfyaSpacing.l),
                _MethodToggle(
                  phoneLabel: l.signInTabPhone,
                  idLabel: l.signInTabId,
                  method: _method,
                  onChanged: _busy
                      ? null
                      : (m) => setState(() {
                          _method = m;
                          _error = null;
                        }),
                ),
                const SizedBox(height: AfyaSpacing.l),
                if (_method == _Method.phone) ..._phoneForm(l, theme) else ..._idForm(l, theme),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _phoneForm(AppLocalizations l, ThemeData theme) {
    return [
      Text(l.otpPhoneLabel, style: theme.textTheme.titleSmall),
      const SizedBox(height: AfyaSpacing.s),
      TextField(
        controller: _phone,
        enabled: !_busy,
        keyboardType: TextInputType.phone,
        textInputAction: TextInputAction.done,
        autofillHints: const [AutofillHints.telephoneNumberNational],
        enableSuggestions: false,
        autocorrect: false,
        maxLength: 17,
        // Digits, spaces, hyphens and a leading plus are typed or pasted; letters cannot be entered.
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+ \-]'))],
        onSubmitted: (_) => _requestCode(),
        onChanged: (_) {
          if (_phoneError != null) setState(() => _phoneError = null);
        },
        style: theme.textTheme.titleMedium?.copyWith(letterSpacing: 0.5),
        decoration: InputDecoration(
          hintText: l.otpPhoneHint,
          counterText: '',
          errorText: _phoneError,
          errorMaxLines: 3,
          prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 48),
          // "+255 |" as in the design: the country code is fixed and the person types the nine digits.
          prefixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.only(left: AfyaSpacing.m, right: AfyaSpacing.s + 2),
                child: Text('+255', style: TextStyle(fontWeight: FontWeight.w700, color: AfyaColors.ink)),
              ),
              Container(width: 1, height: 22, color: AfyaColors.hairline),
              const SizedBox(width: AfyaSpacing.s + 4),
            ],
          ),
        ),
      ),
      const SizedBox(height: AfyaSpacing.xs),
      Text(l.otpSmsNote, style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft)),
      const SizedBox(height: AfyaSpacing.m),
      if (_error != null) ...[InlineMessage(_error!), const SizedBox(height: AfyaSpacing.m)],
      BusyButton(label: l.otpRequest.toUpperCase(), busy: _busy, onPressed: _requestCode),
    ];
  }

  List<Widget> _idForm(AppLocalizations l, ThemeData theme) {
    return [
      SoftCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CircleIcon(Icons.verified_user_outlined, size: 40),
            const SizedBox(width: AfyaSpacing.m - 4),
            Expanded(child: Text(l.signInExplain, style: theme.textTheme.bodyMedium)),
          ],
        ),
      ),
      const SizedBox(height: AfyaSpacing.l),
      if (_error != null) ...[InlineMessage(_error!), const SizedBox(height: AfyaSpacing.m)],
      BusyButton(label: l.signInButton, busy: _busy, onPressed: _signInWithBrowser),
    ];
  }
}

/// The elevated two-way switch of design three (`Mobile Number` / `Afya Hub ID`): a white card with a soft shadow and
/// the chosen side filled with the primary colour.
class _MethodToggle extends StatelessWidget {
  const _MethodToggle({required this.phoneLabel, required this.idLabel, required this.method, required this.onChanged});

  final String phoneLabel;
  final String idLabel;
  final _Method method;
  final ValueChanged<_Method>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AfyaSpacing.radius),
        border: Border.all(color: AfyaColors.hairline),
        boxShadow: const [BoxShadow(color: Color(0x14151B33), blurRadius: 16, offset: Offset(0, 6))],
      ),
      child: Row(
        children: [
          _Segment(
            label: phoneLabel,
            selected: method == _Method.phone,
            onTap: onChanged == null ? null : () => onChanged!(_Method.phone),
          ),
          _Segment(
            label: idLabel,
            selected: method == _Method.id,
            onTap: onChanged == null ? null : () => onChanged!(_Method.id),
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: AfyaSpacing.s),
            decoration: BoxDecoration(
              color: selected ? AfyaColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: selected ? Colors.white : AfyaColors.ink,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
