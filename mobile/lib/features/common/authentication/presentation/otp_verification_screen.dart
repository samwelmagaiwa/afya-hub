import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/errors/api_failure.dart';
import '../../../../core/security/phone_number.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../../shared/widgets/failure_message.dart';
import '../../../../shared/widgets/language_switch.dart';
import '../data/phone_sign_in_repository.dart';
import 'otp_failure_message.dart';

/// The code step of phone sign-in (design three: "Start by verifying your number", boxes, "Resend OTP", SUBMIT).
///
/// The six digits go to the identity provider through the session manager, never to the API. Wrong, expired and used
/// codes come back as one answer, and this screen gives one message for all of them. After five wrong codes the
/// challenge is treated as dead and a new code must be asked for; a code is also dead when its time is up. The code
/// and the number are never logged. The code lives only in this screen's controllers; after a right code the session
/// manager keeps the number in memory so registration can start with it.
class OtpVerificationScreen extends ConsumerStatefulWidget {
  const OtpVerificationScreen({super.key, required this.phone, required this.challenge});

  final PhoneNumber phone;
  final SignInCodeChallenge challenge;

  @override
  ConsumerState<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen> {
  static const _length = 6;

  /// The server kills a challenge after five wrong codes; the app stops sending at the same point.
  static const _maxWrong = 5;

  late final List<TextEditingController> _controllers = List.generate(_length, (_) => TextEditingController());
  late final List<FocusNode> _nodes = List.generate(_length, (i) {
    final node = FocusNode();
    node.addListener(() {
      // Typing in a filled box replaces its digit.
      if (node.hasFocus) {
        _controllers[i].selection = TextSelection(baseOffset: 0, extentOffset: _controllers[i].text.length);
      }
      if (mounted) setState(() {});
    });
    return node;
  });

  late SignInCodeChallenge _challenge = widget.challenge;
  late DateTime _expiresAt;
  late DateTime _resendAt;
  Timer? _ticker;
  int _wrong = 0;
  bool _busy = false;
  bool _resending = false;
  bool _resent = false;
  String? _error;

  DateTime get _now => ref.read(clockProvider)();
  bool get _locked => _wrong >= _maxWrong;
  bool get _expired => !_expiresAt.isAfter(_now);
  String get _code => _controllers.map((c) => c.text).join();

  @override
  void initState() {
    super.initState();
    _arm(_challenge);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final n in _nodes) {
      n.dispose();
    }
    super.dispose();
  }

  /// Starts the clocks for a challenge: when the code stops being valid and when a new one may be asked for.
  void _arm(SignInCodeChallenge challenge) {
    final now = _now;
    _expiresAt = now.add(challenge.validFor);
    _resendAt = now.add(challenge.resendAfter);
    _startTicker();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      final t = _now;
      setState(() {});
      // Nothing left to count: stop waking the screen up every second.
      if (!_expiresAt.isAfter(t) && !_resendAt.isAfter(t)) timer.cancel();
    });
  }

  void _clearBoxes() {
    for (final c in _controllers) {
      c.clear();
    }
    _nodes.first.requestFocus();
  }

  void _onChanged(int i, String value) {
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length > 1) {
      // A pasted or auto-filled code: spread it over the boxes from here.
      var j = 0;
      for (var k = i; k < _length && j < digits.length; k++, j++) {
        _controllers[k].text = digits[j];
      }
      _nodes[(i + digits.length).clamp(0, _length - 1)].requestFocus();
    } else if (digits.length == 1) {
      _controllers[i].text = digits;
      if (i + 1 < _length) _nodes[i + 1].requestFocus();
    } else if (i > 0) {
      _nodes[i - 1].requestFocus();
    }
    setState(() => _error = null);
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    final code = _code;
    if (_busy || _locked || _expired) return;
    if (code.length != _length) {
      setState(() => _error = l.otpInvalidCode);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(sessionManagerProvider)
          .signInWithCode(challengeId: _challenge.challengeId, code: code, phone: widget.phone);
      // The gate now shows the signed-in area; remove this screen, the sign-in screen and the welcome screen.
      navigator.popUntil((route) => route.isFirst);
    } on ApiFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        switch (e.kind) {
          case FailureKind.unauthorized:
            // Wrong, expired or used: one answer, one message.
            _wrong++;
            _error = _locked ? l.otpLocked : l.otpWrong;
            _clearBoxes();
          case FailureKind.invalid:
            _error = l.otpInvalidCode;
          case FailureKind.rateLimited:
            _error = otpRequestFailureMessage(l, e);
          default:
            // Offline, timeout, server: the digits stay so the person can try again.
            _error = failureMessage(l, e);
        }
      });
    }
  }

  Future<void> _resend() async {
    final l = AppLocalizations.of(context);
    if (_resending || _busy || _resendAt.isAfter(_now)) return;
    setState(() {
      _resending = true;
      _error = null;
    });
    try {
      final next = await ref.read(phoneSignInRepositoryProvider).requestCode(widget.phone);
      if (!mounted) return;
      setState(() {
        _resending = false;
        _challenge = next;
        _wrong = 0;
        _resent = true;
        _arm(next);
        _clearBoxes();
      });
    } on ApiFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _resending = false;
        _error = otpRequestFailureMessage(l, e);
        // Honour the wait the server asked for.
        final wait = e.retryAfter;
        if (e.kind == FailureKind.rateLimited && wait != null) {
          _resendAt = _now.add(wait);
          _startTicker();
        }
      });
    }
  }

  static String _mmss(Duration d) {
    final total = (d.inMilliseconds / 1000).ceil().clamp(0, 359999);
    return '${total ~/ 60}:${(total % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final now = _now;
    final expiresIn = _expiresAt.difference(now);
    final resendIn = _resendAt.difference(now);
    final expired = expiresIn <= Duration.zero;
    final canResend = resendIn <= Duration.zero;
    final canSubmit = _code.length == _length && !_busy && !_locked && !expired;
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
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AfyaSpacing.screen + 6, AfyaSpacing.xs, AfyaSpacing.screen + 6, AfyaSpacing.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: _resent ? const _ResentIllustration(key: ValueKey('resent')) : const _PhoneIllustration(key: ValueKey('phone')),
                ),
              ),
              if (_resent) ...[
                const SizedBox(height: AfyaSpacing.s),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    l.otpResent,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(color: AfyaColors.inkSoft),
                  ),
                ),
              ],
              const SizedBox(height: AfyaSpacing.m),
              Text(l.otpTitle, textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
              const SizedBox(height: AfyaSpacing.s),
              Text(
                l.otpSentTo,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: AfyaColors.inkSoft),
              ),
              const SizedBox(height: AfyaSpacing.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      widget.phone.display,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: l.otpEditNumber,
                    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                    onPressed: _busy ? null : () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.edit_outlined, size: 18, color: AfyaColors.ink),
                  ),
                ],
              ),
              const SizedBox(height: AfyaSpacing.s),
              Row(
                children: [
                  for (var i = 0; i < _length; i++) ...[
                    if (i > 0) const SizedBox(width: AfyaSpacing.s),
                    Expanded(child: _box(i, l, theme)),
                  ],
                ],
              ),
              const SizedBox(height: AfyaSpacing.m),
              Text(
                expired ? l.otpExpired : l.otpExpiresIn(_mmss(expiresIn)),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(color: expired ? AfyaColors.danger : AfyaColors.inkSoft),
              ),
              if (_error != null) ...[const SizedBox(height: AfyaSpacing.m), InlineMessage(_error!)],
              const SizedBox(height: AfyaSpacing.s),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(l.otpDidntGet, style: theme.textTheme.bodySmall?.copyWith(color: AfyaColors.inkSoft)),
                  TextButton(
                    onPressed: canResend && !_resending && !_busy ? _resend : null,
                    child: Text(canResend ? l.otpResend : l.otpResendIn(_mmss(resendIn))),
                  ),
                ],
              ),
              const SizedBox(height: AfyaSpacing.s),
              BusyButton(label: l.otpSubmit.toUpperCase(), busy: _busy, onPressed: canSubmit ? _submit : null),
            ],
          ),
        ),
      ),
    );
  }

  Widget _box(int i, AppLocalizations l, ThemeData theme) {
    final filled = _controllers[i].text.isNotEmpty || _nodes[i].hasFocus;
    return Semantics(
      label: l.otpDigitLabel('${i + 1}'),
      child: SizedBox(
        height: 54,
        child: TextField(
          controller: _controllers[i],
          focusNode: _nodes[i],
          enabled: !_busy,
          autofocus: i == 0,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          textInputAction: i == _length - 1 ? TextInputAction.done : TextInputAction.next,
          autocorrect: false,
          enableSuggestions: false,
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9]')), LengthLimitingTextInputFormatter(_length)],
          style: theme.textTheme.titleLarge,
          onChanged: (v) => _onChanged(i, v),
          onSubmitted: (_) {
            if (_code.length == _length) _submit();
          },
          decoration: InputDecoration(
            contentPadding: EdgeInsets.zero,
            counterText: '',
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AfyaSpacing.radius - 4),
              borderSide: BorderSide(color: filled ? AfyaColors.primary : AfyaColors.hairline, width: filled ? 1.5 : 1.2),
            ),
          ),
        ),
      ),
    );
  }
}

/// The design's phone with chat lines and an envelope badge, drawn in the app's palette.
class _PhoneIllustration extends StatelessWidget {
  const _PhoneIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: 156,
        height: 136,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 124,
              height: 124,
              decoration: const BoxDecoration(color: AfyaColors.tint, shape: BoxShape.circle),
            ),
            Transform.rotate(
              angle: -0.07,
              child: Container(
                width: 68,
                height: 108,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: AfyaColors.primary,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: const [BoxShadow(color: Color(0x22334CFA), blurRadius: 14, offset: Offset(0, 6))],
                ),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(7, 10, 7, 8),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(alignment: Alignment.centerRight, child: _line(32, AfyaColors.tintStrong)),
                      const SizedBox(height: 6),
                      Align(alignment: Alignment.centerLeft, child: _line(38, AfyaColors.tint)),
                      const SizedBox(height: 6),
                      Align(alignment: Alignment.centerRight, child: _line(28, AfyaColors.tintStrong)),
                      const Spacer(),
                      Container(
                        height: 8,
                        decoration: BoxDecoration(
                          color: AfyaColors.primary.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Positioned(left: 14, top: 22, child: _Envelope()),
          ],
        ),
      ),
    );
  }

  static Widget _line(double width, Color color) =>
      Container(width: width, height: 14, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)));
}

/// The design's "OTP resent" picture: a tick on the soft circle with the envelope badge.
class _ResentIllustration extends StatelessWidget {
  const _ResentIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return const ExcludeSemantics(
      child: SizedBox(
        width: 156,
        height: 136,
        child: Stack(
          alignment: Alignment.center,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(color: AfyaColors.tint, shape: BoxShape.circle),
              child: SizedBox(width: 124, height: 124),
            ),
            Icon(Icons.check_rounded, size: 62, color: AfyaColors.primary),
            Positioned(left: 14, top: 14, child: _Envelope(compact: true)),
          ],
        ),
      ),
    );
  }
}

class _Envelope extends StatelessWidget {
  const _Envelope({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final width = compact ? 38.0 : 48.0;
    final height = compact ? 28.0 : 34.0;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: const Color(0xFFF6B73C),
            borderRadius: BorderRadius.circular(6),
            boxShadow: const [BoxShadow(color: Color(0x260F172A), blurRadius: 8, offset: Offset(0, 4))],
          ),
          child: CustomPaint(painter: _FoldPainter()),
        ),
        Positioned(
          left: -7,
          top: -7,
          child: Container(
            width: compact ? 18 : 22,
            height: compact ? 18 : 22,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AfyaColors.primary, shape: BoxShape.circle),
            child: Text(
              '1',
              style: TextStyle(color: Colors.white, fontSize: compact ? 10 : 12, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    );
  }
}

class _FoldPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFFFD87D)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(2, 3)
      ..lineTo(size.width / 2, size.height * 0.56)
      ..lineTo(size.width - 2, 3);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
