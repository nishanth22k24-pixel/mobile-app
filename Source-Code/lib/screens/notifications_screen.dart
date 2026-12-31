import 'package:material_ui/material_ui.dart';

import '../providers/seatright_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/seatright_widgets.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key, required this.controller});

  final SeatRightController controller;

  @override
  Widget build(BuildContext context) {
    final unread = controller.unreadNotifications;
    return ResponsiveContent(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Safety Notifications', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                    Text(
                      unread > 0 ? '$unread unread recall & safety alerts' : 'You are all caught up',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              if (unread > 0)
                TextButton.icon(
                  onPressed: controller.markAllNotificationsRead,
                  icon: const Icon(Icons.done_all),
                  label: const Text('Mark all read'),
                ),
            ],
          ),
          const SizedBox(height: 14),
          ...controller.notifications.map((n) {
            final Color color = switch (n.severity) {
              'warning' => AppColors.alertAmber,
              'danger' => AppColors.alertRed,
              'success' => AppColors.safetyGreen,
              _ => AppColors.trustBlue,
            };
            final IconData icon = switch (n.severity) {
              'warning' => Icons.warning_amber_rounded,
              'danger' => Icons.error_outline_rounded,
              'success' => Icons.verified_rounded,
              _ => Icons.notifications_active_outlined,
            };
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              color: n.isRead ? null : color.withValues(alpha: 0.04),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                leading: CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.14),
                  child: Icon(icon, color: color),
                ),
                title: Row(
                  children: [
                    Expanded(
                      child: Text(
                        n.title,
                        style: TextStyle(fontWeight: n.isRead ? FontWeight.w600 : FontWeight.w800),
                      ),
                    ),
                    if (!n.isRead)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                      ),
                  ],
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(n.body, style: const TextStyle(height: 1.35)),
                      const SizedBox(height: 6),
                      Text(
                        '${n.category} • ${n.createdAt.split('T').first}',
                        style: TextStyle(fontSize: 11.5, color: color, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                onTap: n.isRead ? null : () => controller.markNotificationRead(n.id),
              ),
            );
          }),
        ],
      ),
    );
  }
}
