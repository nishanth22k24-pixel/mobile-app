import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/seatright_models.dart';
import 'package:rainwater_calculator/providers/seatright_controller.dart';
import 'package:rainwater_calculator/screens/profile_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Splash screen displays logo, tagline, and transitions to 3-slide onboarding', (tester) async {
    final controller = SeatRightController();
    await tester.pumpWidget(SeatRightApp(controller: controller, autoInitialize: false));

    expect(find.text('SeatRight'), findsOneWidget);
    expect(find.text('Every journey, a safer journey'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);

    await tester.ensureVisible(find.text('Get Started'));
    await tester.tap(find.text('Get Started'));
    await tester.pump(const Duration(milliseconds: 300));

    // Slide 1: Recommendations
    expect(find.text('Smart Car-Seat Recommendations'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    // Slide 2: Installation Guidance
    expect(find.text('Step-by-Step Installation Guidance'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    // Slide 3: AI Safety Assistance
    expect(find.text('AI Safety Assistance 24/7'), findsOneWidget);
    await tester.tap(find.text('Get Started'));
    await tester.pump(const Duration(milliseconds: 300));

    // Lands on Auth screen
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('Auth screen renders Sign In, Sign Up, OTP, Google, Apple, and Guest options', (tester) async {
    final controller = SeatRightController();
    await tester.pumpWidget(SeatRightApp(controller: controller, autoInitialize: false, skipIntro: true));

    expect(find.text('SeatRight'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign Up'), findsOneWidget);
    expect(find.text('Phone OTP'), findsOneWidget);
    expect(find.text('Google'), findsOneWidget);
    expect(find.text('Apple'), findsOneWidget);
    expect(find.text('Continue as Guest'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
  });

  testWidgets('Guest access redirects to dashboard and logout returns to auth', (tester) async {
    final controller = SeatRightController();
    await tester.pumpWidget(SeatRightApp(controller: controller, autoInitialize: false, skipIntro: true));

    await tester.ensureVisible(find.text('Continue as Guest'));
    await tester.tap(find.text('Continue as Guest'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Hello, Guest'), findsOneWidget);

    await controller.logout();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('Authenticated parent sees dashboard, children, and navigation', (tester) async {
    final controller = SeatRightController();
    controller.currentUser = const UserProfile(
      id: 1,
      name: 'Maya Patel',
      email: 'parent@seatright.app',
      role: 'parent',
      vehicleModel: 'Honda CR-V 2024',
      region: 'United States',
    );
    await tester.pumpWidget(SeatRightApp(controller: controller, autoInitialize: false, skipIntro: true));

    expect(find.text('Hello, Maya'), findsOneWidget);
    expect(find.text('Child Profiles'), findsOneWidget);
    expect(find.text('Find Best Seat'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Aarav'), 200);
    expect(find.text('Aarav'), findsOneWidget);
  });

  testWidgets('Profile management screen renders preferences and delete account dialog', (tester) async {
    final controller = SeatRightController();
    controller.currentUser = const UserProfile(
      id: 1,
      name: 'Maya Patel',
      email: 'parent@seatright.app',
      role: 'parent',
      vehicleModel: 'Honda CR-V 2024',
      region: 'United States',
      phone: '+1-555-0142',
      address: '42 Maple St, Austin, TX',
      preferredLanguage: 'English',
    );
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ProfileScreen(controller: controller))));

    expect(find.text('Parent Profile Management'), findsOneWidget);
    expect(find.text('Change Profile Photo'), findsOneWidget);
    expect(find.text('Preferred Language'), findsOneWidget);
    final mainScroll = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Notification Preferences'), 250, scrollable: mainScroll);
    expect(find.text('Notification Preferences'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Delete Account'), 250, scrollable: mainScroll);
    await tester.ensureVisible(find.text('Delete Account'));
    await tester.pumpAndSettle();
    expect(find.text('Delete Account'), findsOneWidget);

    await tester.tap(find.text('Delete Account'));
    await tester.pumpAndSettle();
    expect(find.text('Delete Account?'), findsOneWidget);
    expect(find.text('Type DELETE to confirm'), findsOneWidget);
  });

  test('Stage classifier recommends expected child seat stages', () {
    expect(SeatRightController.classifyStage(6, 7.5, 65).$1, 'Rear-Facing Infant');
    expect(SeatRightController.classifyStage(24, 12.5, 86).$1, 'Convertible (Rear/Forward)');
    expect(SeatRightController.classifyStage(42, 16.0, 99).$1, 'Forward-Facing Harness');
    expect(SeatRightController.classifyStage(60, 20.0, 112).$1, 'High-Back Booster');
    expect(SeatRightController.classifyStage(108, 30.0, 134).$1, 'Backless Booster');
  });
}
