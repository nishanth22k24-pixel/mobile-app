import 'package:material_ui/material_ui.dart';

import '../models/seatright_models.dart';
import '../providers/seatright_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/seatright_widgets.dart';

class ChildrenScreen extends StatelessWidget {
  const ChildrenScreen({
    super.key,
    required this.controller,
    required this.onRecommendForChild,
  });

  final SeatRightController controller;
  final ValueChanged<ChildProfile> onRecommendForChild;

  void _openEditor(BuildContext context, [ChildProfile? existing]) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final ageCtrl = TextEditingController(text: existing?.ageMonths.toString() ?? '12');
    final weightCtrl = TextEditingController(text: existing?.weightKg.toString() ?? '9.5');
    final heightCtrl = TextEditingController(text: existing?.heightCm.toString() ?? '75');
    final vehicleCtrl = TextEditingController(
      text: existing?.vehicleModel ?? controller.currentUser?.vehicleModel ?? '',
    );
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    var hasIsofix = existing?.hasIsofix ?? true;
    var position = existing?.seatPosition ?? 'Rear Center';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 4, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null ? 'Add Child Profile' : 'Edit ${existing.name}',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Child Name', prefixIcon: Icon(Icons.child_care)),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: ageCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Age (months)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: weightCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Weight (kg)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: heightCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Height (cm)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: vehicleCtrl,
                  decoration: const InputDecoration(labelText: 'Vehicle Model', prefixIcon: Icon(Icons.directions_car_outlined)),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: position,
                  decoration: const InputDecoration(labelText: 'Preferred Seat Position'),
                  items: const ['Rear Center', 'Rear Left', 'Rear Right']
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (v) => setModalState(() => position = v ?? 'Rear Center'),
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Vehicle has ISOFIX / LATCH anchors'),
                  value: hasIsofix,
                  onChanged: (v) => setModalState(() => hasIsofix = v),
                ),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(labelText: 'Safety Notes (optional)'),
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () async {
                    final name = nameCtrl.text.trim();
                    final age = int.tryParse(ageCtrl.text.trim()) ?? 0;
                    final weight = double.tryParse(weightCtrl.text.trim()) ?? 0;
                    final height = double.tryParse(heightCtrl.text.trim()) ?? 0;
                    if (name.isEmpty || weight <= 0 || height <= 0) return;
                    await controller.saveChild(
                      id: existing?.id,
                      name: name,
                      ageMonths: age,
                      weightKg: weight,
                      heightCm: height,
                      vehicleModel: vehicleCtrl.text.trim(),
                      hasIsofix: hasIsofix,
                      seatPosition: position,
                      notes: notesCtrl.text.trim(),
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  icon: const Icon(Icons.save),
                  label: Text(existing == null ? 'Save Child Profile' : 'Update Profile'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveContent(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Child Profiles', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                    Text(
                      'Track age, weight, height, and vehicle anchorage for accurate seat sizing.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () => _openEditor(context),
                icon: const Icon(Icons.add),
                label: const Text('Add Child'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (controller.children.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: Text('No child profiles yet. Tap "Add Child" to get started.')),
              ),
            )
          else
            ...controller.children.map(
              (child) => Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: AppColors.mintGreen,
                            child: Text(
                              child.name[0].toUpperCase(),
                              style: const TextStyle(color: AppColors.deepGreen, fontWeight: FontWeight.w800, fontSize: 18),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(child.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                                const SizedBox(height: 4),
                                StageChip(stage: child.recommendedStage),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Edit profile',
                            onPressed: () => _openEditor(context, child),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            tooltip: 'Delete profile',
                            onPressed: () => controller.deleteChild(child.id),
                            icon: const Icon(Icons.delete_outline, color: AppColors.alertRed),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _InfoTag(icon: Icons.cake_outlined, label: child.ageLabel),
                          _InfoTag(icon: Icons.monitor_weight_outlined, label: '${child.weightKg} kg'),
                          _InfoTag(icon: Icons.height, label: '${child.heightCm} cm'),
                          _InfoTag(icon: Icons.airline_seat_recline_extra, label: child.seatPosition),
                          _InfoTag(
                            icon: child.hasIsofix ? Icons.check_circle_outline : Icons.info_outline,
                            label: child.hasIsofix ? 'ISOFIX Ready' : 'Belt Install',
                          ),
                        ],
                      ),
                      if (child.vehicleModel.isNotEmpty || child.notes.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          [if (child.vehicleModel.isNotEmpty) 'Vehicle: ${child.vehicleModel}', if (child.notes.isNotEmpty) child.notes].join(' • '),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.tonalIcon(
                          onPressed: () => onRecommendForChild(child),
                          icon: const Icon(Icons.auto_awesome, size: 18),
                          label: const Text('Run AI Seat Match'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _InfoTag extends StatelessWidget {
  const _InfoTag({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.trustBlue),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
