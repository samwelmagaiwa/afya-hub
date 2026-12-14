import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/design_system/afya_theme.dart';
import '../../../../shared/widgets/design_widgets.dart';
import '../../../common/notifications/presentation/notifications_screen.dart';
import '../../../common/profile/presentation/profile_screen.dart';
import '../../../provider/shell/presentation/provider_shell.dart';
import '../../appointments/presentation/my_appointments_screen.dart';
import '../../home/presentation/home_screen.dart';

/// The patient area as in the design: Home, Appointments, Notifications, Profile. Finding a provider opens from Home
/// ("Book appointment"). Each tab is built when first opened so a fresh sign-in does not fire every request at once.
class PatientShell extends ConsumerStatefulWidget {
  const PatientShell({super.key, required this.context});

  final AccountContext context;

  @override
  ConsumerState<PatientShell> createState() => _PatientShellState();
}

class _PatientShellState extends ConsumerState<PatientShell> {
  int _index = 0;
  final _visited = <int>{0};

  void _go(int i) => setState(() {
    _index = i;
    _visited.add(i);
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final account = widget.context;
    final unread = ref.watch(inboxProvider).asData?.value.unread ?? 0;
    final professional = account.professional;
    Widget tab(int i) {
      if (!_visited.contains(i)) return const SizedBox.shrink();
      return switch (i) {
        0 => HomeScreen(account: account, onGoTo: _go),
        1 => const MyAppointmentsScreen(),
        2 => const NotificationsScreen(),
        _ => ProfileScreen(
          account: account,
          onSwitchArea: professional?.bookable == true
              ? () =>
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ProviderShell(context: account)))
              : null,
          switchLabel: l.switchToProviderArea,
        ),
      };
    }

    return Scaffold(
      body: IndexedStack(index: _index, children: [for (var i = 0; i < 4; i++) tab(i)]),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AfyaColors.hairline)),
          boxShadow: [BoxShadow(color: Color(0x0F0450D6), blurRadius: 16, offset: Offset(0, -4))],
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _go,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home),
              label: l.tabHome,
            ),
            NavigationDestination(
              icon: const Icon(Icons.calendar_month_outlined),
              selectedIcon: const Icon(Icons.calendar_month),
              label: l.tabAppointments,
            ),
            NavigationDestination(
              icon: NavIcon(icon: Icons.notifications_none, count: unread),
              selectedIcon: NavIcon(icon: Icons.notifications, count: unread),
              label: l.tabNotifications,
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline),
              selectedIcon: const Icon(Icons.person),
              label: l.tabProfile,
            ),
          ],
        ),
      ),
    );
  }
}
