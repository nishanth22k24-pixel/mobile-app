import 'package:material_ui/material_ui.dart';

import '../models/seatright_models.dart';
import '../providers/seatright_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/seatright_widgets.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.controller,
    required this.onNavigate,
    required this.onRecommendForChild,
  });

  final SeatRightController controller;
  final ValueChanged<int> onNavigate;
  final ValueChanged<ChildProfile> onRecommendForChild;

  @override
  Widget build(BuildContext context) {
    final user = controller.currentUser;
    final completedSteps = controller.guides.fold<int>(0, (sum, g) => sum + g.completedSteps.length);
    final totalSteps = controller.guides.fold<int>(0, (sum, g) => sum + g.steps.length);
    final readinessPct = totalSteps == 0 ? 0 : ((completedSteps / totalSteps) * 100).round();

    return ResponsiveContent(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.deepBlue, AppColors.trustBlue, AppColors.safetyGreen],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: AppColors.trustBlue.withValues(alpha: 0.22),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'AI-POWERED PROTECTION',
                        style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.6),
                      ),
                    ),
                    const Spacer(),
                    BackendStatusPill(online: controller.isBackendOnline, onTap: controller.checkHealthAndSync),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Hello, ${user?.name.split(' ').first ?? 'Parent'}',
                  style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  user?.vehicleModel.isNotEmpty == true
                      ? 'Monitoring child car-seat safety for ${user!.vehicleModel} (${user.region}).'
                      : 'Every trip checked with AI recommendations, installation guides, and live safety alerts.',
                  style: const TextStyle(color: Colors.white70, fontSize: 14.5, height: 1.35),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: () => onNavigate(2),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.deepBlue,
                      ),
                      icon: const Icon(Icons.auto_awesome),
                      label: const Text('Find Best Seat', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => onNavigate(4),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white54),
                      ),
                      icon: const Icon(Icons.smart_toy_outlined),
                      label: const Text('Ask AI Support'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 700 ? 4 : 2;
              final spacing = 12.0;
              final cardWidth = (constraints.maxWidth - spacing * (cols - 1)) / cols;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  SizedBox(
                    width: cardWidth,
                    child: MetricCard(
                      icon: Icons.child_care,
                      label: 'Child Profiles',
                      value: '${controller.children.length}',
                      color: AppColors.trustBlue,
                      subtitle: 'Active tracking',
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: MetricCard(
                      icon: Icons.event_seat_rounded,
                      label: 'Certified Seats',
                      value: '${controller.seats.length}',
                      color: AppColors.safetyGreen,
                      subtitle: 'FMVSS & i-Size',
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: MetricCard(
                      icon: Icons.checklist_rtl,
                      label: 'Install Readiness',
                      value: '$readinessPct%',
                      color: const Color(0xFF0284C7),
                      subtitle: '$completedSteps/$totalSteps checks',
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: MetricCard(
                      icon: Icons.notifications_active_outlined,
                      label: 'Unread Alerts',
                      value: '${controller.unreadNotifications}',
                      color: controller.unreadNotifications > 0 ? AppColors.alertAmber : AppColors.safetyGreen,
                      subtitle: controller.unreadNotifications > 0 ? 'Review recalls' : 'All clear',
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Your Children', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              TextButton.icon(
                onPressed: () => onNavigate(1),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Manage'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (controller.children.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    const Icon(Icons.child_friendly, color: AppColors.trustBlue, size: 32),
                    const SizedBox(width: 14),
                    const Expanded(child: Text('Add a child profile to unlock personalized AI seat recommendations.')),
                    FilledButton(onPressed: () => onNavigate(1), child: const Text('Add Child')),
                  ],
                ),
              ),
            )
          else
            ...controller.children.take(3).map(
                  (child) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: AppColors.skyBlue,
                            child: Text(
                              child.name.isEmpty ? '?' : child.name[0].toUpperCase(),
                              style: const TextStyle(color: AppColors.trustBlue, fontWeight: FontWeight.w800, fontSize: 18),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(child.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                                const SizedBox(height: 3),
                                Text(
                                  '${child.ageLabel} • ${child.weightKg} kg • ${child.heightCm} cm',
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                                      ),
                                ),
                                const SizedBox(height: 6),
                                StageChip(stage: child.recommendedStage),
                              ],
                            ),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: () => onRecommendForChild(child),
                            icon: const Icon(Icons.auto_awesome, size: 16),
                            label: const Text('Match'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
          const SizedBox(height: 16),
          Text('Safety Hub', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _QuickActionChip(icon: Icons.build_circle_outlined, label: 'Install Guides', color: AppColors.trustBlue, onTap: () => onNavigate(3)),
              _QuickActionChip(icon: Icons.smart_toy_outlined, label: 'AI Safety Chat', color: AppColors.safetyGreen, onTap: () => onNavigate(4)),
              _QuickActionChip(icon: Icons.gavel_outlined, label: 'Regulations', color: const Color(0xFF0284C7), onTap: () => onNavigate(6)),
              _QuickActionChip(icon: Icons.notifications_outlined, label: 'Recall Alerts', color: AppColors.alertAmber, onTap: () => onNavigate(5)),
              if (user?.isAdmin == true)
                _QuickActionChip(icon: Icons.admin_panel_settings_outlined, label: 'Admin Console', color: AppColors.deepBlue, onTap: () => onNavigate(7)),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickActionChip extends StatelessWidget {
  const _QuickActionChip({required this.icon, required this.label, required this.color, required this.onTap});

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 18, color: color),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      onPressed: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    );
  }
}
