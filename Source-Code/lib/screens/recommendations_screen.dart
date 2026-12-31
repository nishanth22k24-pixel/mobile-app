import 'package:material_ui/material_ui.dart';

import '../models/seatright_models.dart';
import '../providers/seatright_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/seatright_widgets.dart';

class RecommendationsScreen extends StatefulWidget {
  const RecommendationsScreen({super.key, required this.controller, this.initialChild});

  final SeatRightController controller;
  final ChildProfile? initialChild;

  @override
  State<RecommendationsScreen> createState() => _RecommendationsScreenState();
}

class _RecommendationsScreenState extends State<RecommendationsScreen> {
  final _nameCtrl = TextEditingController(text: 'Aarav');
  final _ageCtrl = TextEditingController(text: '14');
  final _weightCtrl = TextEditingController(text: '10.4');
  final _heightCtrl = TextEditingController(text: '78');
  final _searchCtrl = TextEditingController();
  bool _hasIsofix = true;
  String _stageFilter = 'All';
  int? _selectedChildId;

  @override
  void initState() {
    super.initState();
    final seed = widget.initialChild ?? (widget.controller.children.isNotEmpty ? widget.controller.children.first : null);
    if (seed != null) {
      _applyChild(seed, trigger: false);
    }
  }

  @override
  void didUpdateWidget(covariant RecommendationsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialChild != null && widget.initialChild?.id != oldWidget.initialChild?.id) {
      _applyChild(widget.initialChild!, trigger: true);
    }
  }

  void _applyChild(ChildProfile c, {bool trigger = false}) {
    _selectedChildId = c.id;
    _nameCtrl.text = c.name;
    _ageCtrl.text = c.ageMonths.toString();
    _weightCtrl.text = c.weightKg.toString();
    _heightCtrl.text = c.heightCm.toString();
    _hasIsofix = c.hasIsofix;
    if (trigger) _runMatch();
  }

  Future<void> _runMatch() async {
    await widget.controller.generateRecommendation(
      childId: _selectedChildId,
      childName: _nameCtrl.text.trim().isEmpty ? 'Child' : _nameCtrl.text.trim(),
      ageMonths: int.tryParse(_ageCtrl.text.trim()) ?? 12,
      weightKg: double.tryParse(_weightCtrl.text.trim()) ?? 10,
      heightCm: double.tryParse(_heightCtrl.text.trim()) ?? 75,
      hasIsofix: _hasIsofix,
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _weightCtrl.dispose();
    _heightCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rec = widget.controller.latestRecommendation;
    final query = _searchCtrl.text.trim().toLowerCase();
    final catalog = widget.controller.seats.where((s) {
      if (_stageFilter != 'All' && s.stage != _stageFilter) return false;
      if (query.isNotEmpty && !'${s.brand} ${s.model} ${s.stage} ${s.certification}'.toLowerCase().contains(query)) {
        return false;
      }
      return true;
    }).toList();

    return ResponsiveContent(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          Text('Car-Seat Recommendations', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(
            'AI-matched seat stages and certified models tailored to your child dimensions.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.controller.children.isNotEmpty) ...[
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: widget.controller.children
                          .map((c) => ChoiceChip(
                                label: Text(c.name),
                                selected: _selectedChildId == c.id,
                                onSelected: (_) => setState(() => _applyChild(c, trigger: true)),
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _nameCtrl,
                          onChanged: (_) => _selectedChildId = null,
                          decoration: const InputDecoration(labelText: 'Child Name'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _ageCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => _selectedChildId = null,
                          decoration: const InputDecoration(labelText: 'Age (mo)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _weightCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          onChanged: (_) => _selectedChildId = null,
                          decoration: const InputDecoration(labelText: 'Weight (kg)'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _heightCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          onChanged: (_) => _selectedChildId = null,
                          decoration: const InputDecoration(labelText: 'Height (cm)'),
                        ),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Prioritize ISOFIX / LATCH compatibility'),
                    value: _hasIsofix,
                    onChanged: (v) => setState(() => _hasIsofix = v),
                  ),
                  FilledButton.icon(
                    onPressed: _runMatch,
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Generate AI Recommendations'),
                  ),
                ],
              ),
            ),
          ),
          if (rec != null) ...[
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.mintGreen,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.safetyGreen.withValues(alpha: 0.35)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.verified_rounded, color: AppColors.safetyGreen),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Recommended for ${rec.childName}: ${rec.recommendedStage}',
                          style: const TextStyle(color: AppColors.deepGreen, fontWeight: FontWeight.w800, fontSize: 15),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(rec.rationale, style: const TextStyle(color: Color(0xFF14532D), fontSize: 13.5, height: 1.35)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ...rec.seats.map((seat) => _SeatCard(seat: seat)),
          ],
          const SizedBox(height: 22),
          Text('Certified Seat Catalog', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Search brand, model, or standard (FMVSS, i-Size)...',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['All', 'Rear-Facing Infant', 'Convertible (Rear/Forward)', 'Forward-Facing Harness', 'High-Back Booster', 'Backless Booster']
                  .map((stage) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(stage),
                          selected: _stageFilter == stage,
                          onSelected: (_) => setState(() => _stageFilter = stage),
                        ),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 10),
          ...catalog.map((seat) => _SeatCard(seat: seat)),
        ],
      ),
    );
  }
}

class _SeatCard extends StatelessWidget {
  const _SeatCard({required this.seat});

  final CarSeat seat;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(seat.fullName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          StageChip(stage: seat.stage),
                          Chip(
                            label: Text(seat.certification, style: const TextStyle(fontSize: 11)),
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (seat.matchScore != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.safetyGreen,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${seat.matchScore}% Match',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11.5),
                        ),
                      ),
                    const SizedBox(height: 6),
                    Text('\$${seat.priceUsd}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.trustBlue)),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star_rounded, size: 15, color: AppColors.alertAmber),
                        Text(seat.safetyRating.toStringAsFixed(1), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(seat.summary, style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.35)),
            const SizedBox(height: 8),
            Text(
              'Weight: ${seat.minWeightKg}–${seat.maxWeightKg} kg  •  Height: ${seat.minHeightCm.toInt()}–${seat.maxHeightCm.toInt()} cm',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.trustBlue),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: seat.keyFeatures
                  .map((f) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.skyBlue,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(f, style: const TextStyle(fontSize: 11, color: AppColors.deepBlue, fontWeight: FontWeight.w600)),
                      ))
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}
