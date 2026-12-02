import 'package:material_ui/material_ui.dart';

import '../models/resident.dart';
import '../services/request_center.dart';
import '../services/mock_auth_service.dart';
import '../theme/portal_theme.dart';
import '../widgets/portal_layout.dart';
import 'entertainment_tab.dart';
import 'home_tab.dart';
import 'map_tab.dart';
import 'more_tab.dart';
import 'services_tab.dart';

/// Main screen after login: bottom navigation with
/// Home · Entertainment · Services · Map · More.
class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.resident,
    required this.onLogout,
    required this.auth,
  });
  final Resident resident;
  final VoidCallback onLogout;
  final MockAuthService auth;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    RequestCenter.instance.loadFor(widget.resident.id);
    mapFocusRequest.addListener(_openMap);
  }

  @override
  void dispose() {
    mapFocusRequest.removeListener(_openMap);
    super.dispose();
  }

  /// "View on map" anywhere in the app switches to the Map tab.
  void _openMap() {
    if (mapFocusRequest.value != null && _index != 3) {
      setState(() => _index = 3);
    }
  }

  static const _tabs = [
    (icon: Icons.home_outlined, selected: Icons.home, label: 'Home'),
    (
      icon: Icons.attractions_outlined,
      selected: Icons.attractions,
      label: 'Entertainment',
    ),
    (
      icon: Icons.room_service_outlined,
      selected: Icons.room_service,
      label: 'Services',
    ),
    (icon: Icons.map_outlined, selected: Icons.map, label: 'Map'),
    (icon: Icons.menu, selected: Icons.menu, label: 'More'),
  ];

  @override
  Widget build(BuildContext context) {
    final animationsEnabled = TickerMode.valuesOf(context).enabled;
    final pages = <Widget>[
      HomeTab(resident: widget.resident),
      const EntertainmentTab(),
      ServicesTab(auth: widget.auth),
      const MapTab(),
      MoreTab(
        resident: widget.resident,
        onLogout: widget.onLogout,
        auth: widget.auth,
      ),
    ];

    return PopScope(
      // Android back: return to Home first, then leave the app.
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _index != 0) setState(() => _index = 0);
      },
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            // Pause animations on tabs that aren't visible.
            for (var i = 0; i < pages.length; i++)
              TickerMode(
                enabled: animationsEnabled && i == _index,
                child: pages[i],
              ),
          ],
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: hapLine)),
          ),
          child: NavigationBarTheme(
            data: NavigationBarThemeData(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              indicatorColor: hapWarmTint,
              indicatorShape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              height: 72,
              labelTextStyle: WidgetStateProperty.resolveWith(
                (states) => TextStyle(
                  fontFamily: hapFont,
                  fontSize: 11.5,
                  fontWeight: states.contains(WidgetState.selected)
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: states.contains(WidgetState.selected)
                      ? hapNavy
                      : hapInk,
                ),
              ),
              iconTheme: WidgetStateProperty.resolveWith(
                (states) => IconThemeData(
                  size: 24,
                  color: states.contains(WidgetState.selected)
                      ? hapNavy
                      : hapInk,
                ),
              ),
            ),
            child: NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              destinations: [
                for (final tab in _tabs)
                  NavigationDestination(
                    icon: Icon(tab.icon),
                    selectedIcon: Icon(tab.selected),
                    label: tab.label,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ComingSoonTab extends StatelessWidget {
  const _ComingSoonTab({
    required this.icon,
    required this.title,
    required this.message,
  });
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return PortalScaffold(
      maxWidth: 520,
      centerVertically: true,
      showHelpButtons: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: hapWarmTint,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Icon(icon, size: 34, color: hapNavy),
          ),
          const SizedBox(height: 22),
          Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: hapHeadlineFont,
                fontSize: 28,
                letterSpacing: 1.2,
                color: hapNavy,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: hapFont,
              fontSize: 15,
              height: 1.45,
              color: hapInk,
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              border: Border.all(color: hapWarmGrey),
              borderRadius: BorderRadius.circular(40),
            ),
            child: const Text(
              'COMING SOON',
              style: TextStyle(
                fontFamily: hapFont,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 2.4,
                color: hapWarmGrey,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
