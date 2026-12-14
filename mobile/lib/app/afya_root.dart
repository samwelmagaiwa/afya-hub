import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/common/authentication/presentation/auth_gate.dart';
import 'afya_app.dart';
import 'providers.dart';

/// The running app: the language the person chose, and the gate that decides between welcome, sign-in and the
/// patient or provider area. [AfyaApp] stays free of providers so its own test needs no scope.
class AfyaRoot extends ConsumerWidget {
  const AfyaRoot({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AfyaApp(home: const AuthGate(), locale: ref.watch(localeProvider));
  }
}
