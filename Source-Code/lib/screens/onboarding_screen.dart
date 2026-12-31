import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../widgets/seatright_illustrations.dart';
import '../widgets/seatright_widgets.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onComplete});

  final VoidCallback onComplete;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingSlideData {
  const _OnboardingSlideData({
    required this.title,
    required this.subtitle,
    required this.highlights,
    required this.primaryIcon,
    required this.secondaryIcon,
    required this.accentColor,
    required this.badgeText,
  });

  final String title;
  final String subtitle;
  final List<String> highlights;
  final IconData primaryIcon;
  final IconData secondaryIcon;
  final Color accentColor;
  final String badgeText;
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _currentPage = 0;

  static const _slides = [
    _OnboardingSlideData(
      title: 'Smart Car-Seat Recommendations',
      subtitle:
          'Match the safest seat stage and certified models to your child’s exact age, weight, height, and vehicle ISOFIX readiness.',
      highlights: [
        'Supports FMVSS 213, UN R129 (i-Size), AIS-145 & more',
        'Scored match % with safety ratings and key features',
      ],
      primaryIcon: Icons.event_seat_rounded,
      secondaryIcon: Icons.auto_awesome_rounded,
      accentColor: AppColors.trustBlue,
      badgeText: 'STEP 1 • SMART MATCH',
    ),
    _OnboardingSlideData(
      title: 'Step-by-Step Installation Guidance',
      subtitle:
          'Follow interactive checklists for ISOFIX/LATCH, seat-belt lock-off, top tether, and harness positioning with real-time progress.',
      highlights: [
        'Clear 1-inch tug test & recline angle checks',
        'Critical airbag and winter-coat safety warnings',
      ],
      primaryIcon: Icons.build_circle_rounded,
      secondaryIcon: Icons.checklist_rounded,
      accentColor: AppColors.safetyGreen,
      badgeText: 'STEP 2 • VERIFIED FIT',
    ),
    _OnboardingSlideData(
      title: 'AI Safety Assistance 24/7',
      subtitle:
          'Ask questions anytime and get instant guidance tailored to your child’s profile, plus recall alerts and global safety laws.',
      highlights: [
        'Personalized rear-facing & booster transition advice',
        'Instant chest-clip, pinch-test, and recall support',
      ],
      primaryIcon: Icons.smart_toy_rounded,
      secondaryIcon: Icons.verified_user_rounded,
      accentColor: Color(0xFF0284C7),
      badgeText: 'STEP 3 • AI COPILOT',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _next() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    } else {
      widget.onComplete();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _currentPage == _slides.length - 1;
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              children: [
                // Top bar with logo + Skip
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 14, 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const BrandLogo(size: 32),
                      TextButton(
                        onPressed: widget.onComplete,
                        child: const Text(
                          'Skip',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
                // Slides
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _slides.length,
                    onPageChanged: (index) => setState(() => _currentPage = index),
                    itemBuilder: (context, index) {
                      final slide = _slides[index];
                      return SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        child: Column(
                          children: [
                            const SizedBox(height: 8),
                            OnboardingSlideArtwork(
                              primaryIcon: slide.primaryIcon,
                              secondaryIcon: slide.secondaryIcon,
                              accentColor: slide.accentColor,
                              badgeText: slide.badgeText,
                            ),
                            const SizedBox(height: 24),
                            Text(
                              slide.title,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF0F172A),
                                  ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              slide.subtitle,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: const Color(0xFF475569),
                                    height: 1.5,
                                    fontSize: 15,
                                  ),
                            ),
                            const SizedBox(height: 20),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  children: slide.highlights
                                      .map(
                                        (h) => Padding(
                                          padding: const EdgeInsets.symmetric(vertical: 5),
                                          child: Row(
                                            children: [
                                              const Icon(Icons.check_circle_rounded, color: AppColors.safetyGreen, size: 19),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Text(
                                                  h,
                                                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                // Bottom indicator & navigation buttons
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(_slides.length, (i) {
                          final active = i == _currentPage;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 240),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: active ? 28 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: active ? AppColors.trustBlue : const Color(0xFFCBD5E1),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          if (_currentPage > 0) ...[
                            OutlinedButton(
                              onPressed: () => _pageController.previousPage(
                                duration: const Duration(milliseconds: 280),
                                curve: Curves.easeOutCubic,
                              ),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              child: const Text('Back'),
                            ),
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _next,
                              style: FilledButton.styleFrom(
                                backgroundColor: isLast ? AppColors.safetyGreen : AppColors.trustBlue,
                                padding: const EdgeInsets.symmetric(vertical: 15),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              icon: Icon(isLast ? Icons.rocket_launch_rounded : Icons.arrow_forward_rounded),
                              label: Text(
                                isLast ? 'Get Started' : 'Next',
                                style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
