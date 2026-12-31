import 'package:material_ui/material_ui.dart';

import 'models/seatright_models.dart';
import 'providers/seatright_controller.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/ai_support_screen.dart';
import 'screens/auth_screen.dart';
import 'screens/children_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/guides_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/recommendations_screen.dart';
import 'screens/regulations_screen.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/seatright_widgets.dart';

class SeatRightApp extends StatefulWidget {
  const SeatRightApp({
    super.key,
    this.controller,
    this.autoInitialize = true,
    this.skipIntro = false,
  });

  final SeatRightController? controller;
  final bool autoInitialize;
  final bool skipIntro;

  @override
  State<SeatRightApp> createState() => _SeatRightAppState();
}

class _SeatRightAppState extends State<SeatRightApp> {
  late final SeatRightController _controller;
  late bool _showSplash;
  bool _showOnboarding = false;
  int _selectedIndex = 0;
  ChildProfile? _selectedChildForRec;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? SeatRightController();
    _showSplash = !widget.skipIntro;
    if (widget.autoInitialize) {
      _controller.initialize();
    }
  }

  void _navigate(int index) {
    setState(() => _selectedIndex = index);
  }

  void _recommendForChild(ChildProfile child) {
    setState(() {
      _selectedChildForRec = child;
      _selectedIndex = 2;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final isAdmin = _controller.currentUser?.isAdmin == true;
        final pages = <Widget>[
          DashboardScreen(controller: _controller, onNavigate: _navigate, onRecommendForChild: _recommendForChild),
          ChildrenScreen(controller: _controller, onRecommendForChild: _recommendForChild),
          RecommendationsScreen(controller: _controller, initialChild: _selectedChildForRec),
          GuidesScreen(controller: _controller),
          AiSupportScreen(controller: _controller),
          NotificationsScreen(controller: _controller),
          RegulationsScreen(controller: _controller),
          if (isAdmin) AdminDashboardScreen(controller: _controller),
          ProfileScreen(controller: _controller),
        ];

        final navItems = <({String label, IconData icon, IconData selectedIcon, int index})>[
          (label: 'Home', icon: Icons.home_outlined, selectedIcon: Icons.home, index: 0),
          (label: 'Children', icon: Icons.child_care_outlined, selectedIcon: Icons.child_care, index: 1),
          (label: 'Seats', icon: Icons.auto_awesome_outlined, selectedIcon: Icons.auto_awesome, index: 2),
          (label: 'Guides', icon: Icons.build_circle_outlined, selectedIcon: Icons.build_circle, index: 3),
          (label: 'AI Help', icon: Icons.smart_toy_outlined, selectedIcon: Icons.smart_toy, index: 4),
          (label: 'Alerts', icon: Icons.notifications_outlined, selectedIcon: Icons.notifications, index: 5),
          (label: 'Laws', icon: Icons.gavel_outlined, selectedIcon: Icons.gavel, index: 6),
          if (isAdmin)
            (label: 'Admin', icon: Icons.admin_panel_settings_outlined, selectedIcon: Icons.admin_panel_settings, index: 7),
          (label: 'Account', icon: Icons.person_outline, selectedIcon: Icons.person, index: isAdmin ? 8 : 7),
        ];

        final safeIndex = _selectedIndex >= pages.length ? 0 : _selectedIndex;

        return MaterialApp(
          title: 'SeatRight',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: _controller.themeMode,
          home: _showSplash
              ? SplashScreen(
                  onGetStarted: () => setState(() {
                    _showSplash = false;
                    _showOnboarding = !_controller.isAuthenticated;
                  }),
                )
              : _showOnboarding
                  ? OnboardingScreen(
                      onComplete: () => setState(() => _showOnboarding = false),
                    )
                  : !_controller.isAuthenticated
                      ? AuthScreen(
                          controller: _controller,
                          onAuthenticated: () => setState(() => _selectedIndex = 0),
                        )
                      : LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 860;
                    final mobileItems = navItems.take(5).toList();
                    final mobileSelected = safeIndex < 5 ? safeIndex : 0;

                    return Scaffold(
                      appBar: AppBar(
                        title: const BrandLogo(size: 32),
                        actions: [
                          IconButton(
                            tooltip: 'Notifications',
                            onPressed: () => _navigate(5),
                            icon: Badge.count(
                              count: _controller.unreadNotifications,
                              isLabelVisible: _controller.unreadNotifications > 0,
                              child: const Icon(Icons.notifications_outlined),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Regulations',
                            onPressed: () => _navigate(6),
                            icon: const Icon(Icons.gavel_outlined),
                          ),
                          if (isAdmin)
                            IconButton(
                              tooltip: 'Admin Dashboard',
                              onPressed: () => _navigate(7),
                              icon: const Icon(Icons.admin_panel_settings_outlined),
                            ),
                          IconButton(
                            tooltip: 'Toggle theme',
                            onPressed: _controller.toggleThemeMode,
                            icon: Icon(_controller.themeMode == ThemeMode.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
                          ),
                          IconButton(
                            tooltip: 'Account',
                            onPressed: () => _navigate(isAdmin ? 8 : 7),
                            icon: const Icon(Icons.account_circle_outlined),
                          ),
                          const SizedBox(width: 6),
                        ],
                      ),
                      body: Row(
                        children: [
                          if (isWide)
                            NavigationRail(
                              selectedIndex: safeIndex,
                              onDestinationSelected: _navigate,
                              extended: constraints.maxWidth >= 1120,
                              destinations: navItems
                                  .map((item) => NavigationRailDestination(
                                        icon: Icon(item.icon),
                                        selectedIcon: Icon(item.selectedIcon),
                                        label: Text(item.label),
                                      ))
                                  .toList(),
                            ),
                          if (isWide) const VerticalDivider(width: 1),
                          Expanded(child: IndexedStack(index: safeIndex, children: pages)),
                        ],
                      ),
                      bottomNavigationBar: isWide
                          ? null
                          : NavigationBar(
                              selectedIndex: mobileSelected,
                              onDestinationSelected: _navigate,
                              destinations: mobileItems
                                  .map((item) => NavigationDestination(
                                        icon: Icon(item.icon),
                                        selectedIcon: Icon(item.selectedIcon),
                                        label: item.label,
                                      ))
                                  .toList(),
                            ),
                    );
                  },
                ),
        );
      },
    );
  }
}
