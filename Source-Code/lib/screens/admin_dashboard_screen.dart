import 'package:material_ui/material_ui.dart';

import '../providers/seatright_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/seatright_widgets.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key, required this.controller});

  final SeatRightController controller;

  void _openAddSeatDialog(BuildContext context) {
    final brandCtrl = TextEditingController();
    final modelCtrl = TextEditingController();
    final certCtrl = TextEditingController(text: 'UN R129 (i-Size)');
    final priceCtrl = TextEditingController(text: '299');
    final summaryCtrl = TextEditingController();
    var stage = 'Convertible (Rear/Forward)';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('Add Certified Seat'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: brandCtrl, decoration: const InputDecoration(labelText: 'Brand')),
                const SizedBox(height: 8),
                TextField(controller: modelCtrl, decoration: const InputDecoration(labelText: 'Model')),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: stage,
                  decoration: const InputDecoration(labelText: 'Stage'),
                  items: const [
                    'Rear-Facing Infant',
                    'Convertible (Rear/Forward)',
                    'Forward-Facing Harness',
                    'High-Back Booster',
                    'Backless Booster',
                  ].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                  onChanged: (v) => setStateDialog(() => stage = v ?? stage),
                ),
                const SizedBox(height: 8),
                TextField(controller: certCtrl, decoration: const InputDecoration(labelText: 'Certification')),
                const SizedBox(height: 8),
                TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Price (USD)')),
                const SizedBox(height: 8),
                TextField(controller: summaryCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Summary')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                if (brandCtrl.text.trim().isEmpty || modelCtrl.text.trim().isEmpty) return;
                await controller.adminAddSeat(
                  brand: brandCtrl.text.trim(),
                  model: modelCtrl.text.trim(),
                  stage: stage,
                  certification: certCtrl.text.trim(),
                  priceUsd: int.tryParse(priceCtrl.text.trim()) ?? 299,
                  summary: summaryCtrl.text.trim(),
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save Seat'),
            ),
          ],
        ),
      ),
    );
  }

  void _openBroadcastDialog(BuildContext context) {
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    var category = 'Recall';
    var severity = 'warning';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('Broadcast Safety Alert'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Alert Title')),
                const SizedBox(height: 8),
                TextField(controller: bodyCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Message Body')),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: const ['Recall', 'Safety Tip', 'Regulation', 'Milestone']
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setStateDialog(() => category = v ?? category),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: severity,
                  decoration: const InputDecoration(labelText: 'Severity'),
                  items: const ['info', 'warning', 'danger', 'success']
                      .map((s) => DropdownMenuItem(value: s, child: Text(s.toUpperCase())))
                      .toList(),
                  onChanged: (v) => setStateDialog(() => severity = v ?? severity),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton.icon(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty || bodyCtrl.text.trim().isEmpty) return;
                await controller.adminBroadcastAlert(
                  title: titleCtrl.text.trim(),
                  body: bodyCtrl.text.trim(),
                  category: category,
                  severity: severity,
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              icon: const Icon(Icons.campaign),
              label: const Text('Send Alert'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final overview = controller.adminOverview;
    final metrics = overview?.metrics ?? const {};
    final stageCounts = overview?.seatStages ?? const {};
    final maxCount = stageCounts.values.isEmpty ? 1 : stageCounts.values.reduce((a, b) => a > b ? a : b);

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
                    Text('Admin Dashboard', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                    Text(
                      'Manage safety catalog, recall broadcasts, users, and compliance metrics.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Refresh metrics',
                onPressed: controller.refreshAdminData,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: () => _openAddSeatDialog(context),
                icon: const Icon(Icons.add),
                label: const Text('Add Seat Model'),
              ),
              FilledButton.tonalIcon(
                onPressed: () => _openBroadcastDialog(context),
                icon: const Icon(Icons.campaign_outlined),
                label: const Text('Broadcast Recall Alert'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 700 ? 4 : 2;
              const spacing = 12.0;
              final w = (constraints.maxWidth - spacing * (cols - 1)) / cols;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  SizedBox(width: w, child: MetricCard(icon: Icons.people_outline, label: 'Parent Accounts', value: '${metrics['users'] ?? 0}', color: AppColors.trustBlue)),
                  SizedBox(width: w, child: MetricCard(icon: Icons.child_care, label: 'Child Profiles', value: '${metrics['children'] ?? 0}', color: AppColors.safetyGreen)),
                  SizedBox(width: w, child: MetricCard(icon: Icons.event_seat_rounded, label: 'Seat Models', value: '${metrics['seats'] ?? 0}', color: const Color(0xFF0284C7))),
                  SizedBox(width: w, child: MetricCard(icon: Icons.notifications_active_outlined, label: 'Alerts Sent', value: '${metrics['notifications'] ?? 0}', color: AppColors.alertAmber)),
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Catalog Distribution by Stage', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  ...stageCounts.entries.map((entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(entry.key, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                Text('${entry.value} models', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.trustBlue)),
                              ],
                            ),
                            const SizedBox(height: 5),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: entry.value / maxCount,
                                minHeight: 8,
                                backgroundColor: AppColors.skyBlue,
                                color: AppColors.safetyGreen,
                              ),
                            ),
                          ],
                        ),
                      )),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Manage Seat Catalog (${controller.seats.length})', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          ...controller.seats.map(
            (seat) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(seat.fullName, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${seat.stage} • ${seat.certification} • \$${seat.priceUsd}'),
                trailing: IconButton(
                  tooltip: 'Remove seat',
                  onPressed: () => controller.adminDeleteSeat(seat.id),
                  icon: const Icon(Icons.delete_outline, color: AppColors.alertRed),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Registered Users (${controller.adminUsers.length})', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          ...controller.adminUsers.map(
            (u) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: u.isAdmin ? AppColors.skyBlue : AppColors.mintGreen,
                  child: Icon(u.isAdmin ? Icons.admin_panel_settings : Icons.person, color: u.isAdmin ? AppColors.trustBlue : AppColors.safetyGreen),
                ),
                title: Text(u.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${u.email} • ${u.region}'),
                trailing: Chip(
                  label: Text(u.role.toUpperCase(), style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
