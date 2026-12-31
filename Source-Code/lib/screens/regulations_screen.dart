import 'package:material_ui/material_ui.dart';

import '../providers/seatright_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/seatright_widgets.dart';

class RegulationsScreen extends StatefulWidget {
  const RegulationsScreen({super.key, required this.controller});

  final SeatRightController controller;

  @override
  State<RegulationsScreen> createState() => _RegulationsScreenState();
}

class _RegulationsScreenState extends State<RegulationsScreen> {
  String _selectedRegion = 'All';

  @override
  Widget build(BuildContext context) {
    final regions = ['All', ...widget.controller.regulations.map((r) => r.region).toSet()];
    final items = widget.controller.regulations
        .where((r) => _selectedRegion == 'All' || r.region == _selectedRegion)
        .toList();

    return ResponsiveContent(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          Text('Safety Regulations', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(
            'Compare global child restraint standards and mandatory rear-facing rules.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: regions
                  .map((region) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(region),
                          selected: _selectedRegion == region,
                          onSelected: (_) => setState(() => _selectedRegion = region),
                        ),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 14),
          ...items.map(
            (reg) => Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.skyBlue,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(reg.region, style: const TextStyle(color: AppColors.deepBlue, fontWeight: FontWeight.w700, fontSize: 12)),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.mintGreen,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(reg.standardCode, style: const TextStyle(color: AppColors.deepGreen, fontWeight: FontWeight.w700, fontSize: 12)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(reg.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(reg.summary, style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.4)),
                    const Divider(height: 20),
                    _RuleRow(label: 'Rear-Facing Minimum', value: reg.rearFacingMin),
                    const SizedBox(height: 6),
                    _RuleRow(label: 'Booster Requirement', value: reg.boosterRule),
                    const SizedBox(height: 6),
                    _RuleRow(label: 'Key Rule', value: reg.stageRule),
                    const SizedBox(height: 8),
                    Text(
                      'Source: ${reg.officialSource} • Effective: ${reg.effectiveDate}',
                      style: TextStyle(fontSize: 11.5, color: Theme.of(context).colorScheme.onSurfaceVariant, fontWeight: FontWeight.w600),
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

class _RuleRow extends StatelessWidget {
  const _RuleRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.check_circle, size: 16, color: AppColors.safetyGreen),
        const SizedBox(width: 8),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13),
              children: [
                TextSpan(text: '$label: ', style: const TextStyle(fontWeight: FontWeight.w700)),
                TextSpan(text: value),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
