import 'package:material_ui/material_ui.dart';

import '../providers/seatright_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/seatright_widgets.dart';

class GuidesScreen extends StatelessWidget {
  const GuidesScreen({super.key, required this.controller});

  final SeatRightController controller;

  @override
  Widget build(BuildContext context) {
    return ResponsiveContent(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          Text('Installation Guides', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(
            'Interactive step-by-step checklists saved to your account.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          ...controller.guides.map((guide) {
            final pct = (guide.progress * 100).round();
            final done = guide.steps.isNotEmpty && guide.completedSteps.length == guide.steps.length;
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              clipBehavior: Clip.antiAlias,
              child: ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                leading: CircleAvatar(
                  backgroundColor: done ? AppColors.mintGreen : AppColors.skyBlue,
                  child: Icon(
                    done ? Icons.check_circle : Icons.build_circle_outlined,
                    color: done ? AppColors.safetyGreen : AppColors.trustBlue,
                  ),
                ),
                title: Text(guide.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          StageChip(stage: guide.stage),
                          Text('${guide.method} • ${guide.durationMinutes} min • ${guide.difficulty}',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: guide.progress,
                                minHeight: 7,
                                backgroundColor: AppColors.skyBlue,
                                color: done ? AppColors.safetyGreen : AppColors.trustBlue,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text('$pct%', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(guide.summary, style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.35)),
                  ),
                  const SizedBox(height: 10),
                  ...List.generate(guide.steps.length, (i) {
                    final checked = guide.completedSteps.contains(i);
                    return CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: checked,
                      onChanged: (_) => controller.toggleGuideStep(guide.id, i),
                      title: Text(
                        '${i + 1}. ${guide.steps[i]}',
                        style: TextStyle(
                          fontSize: 13.5,
                          decoration: checked ? TextDecoration.lineThrough : null,
                          color: checked ? Theme.of(context).colorScheme.onSurfaceVariant : null,
                        ),
                      ),
                    );
                  }),
                  if (guide.warnings.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.alertAmber.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.alertAmber.withValues(alpha: 0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.warning_amber_rounded, color: AppColors.alertAmber, size: 18),
                              SizedBox(width: 6),
                              Text('Safety Warnings', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.alertAmber)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          ...guide.warnings.map((w) => Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Text('• $w', style: const TextStyle(fontSize: 12.5)),
                              )),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
