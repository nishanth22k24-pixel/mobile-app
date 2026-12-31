import 'package:material_ui/material_ui.dart';

import '../providers/seatright_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/seatright_widgets.dart';

class _AvatarOption {
  const _AvatarOption(this.id, this.label, this.icon, this.bg, this.fg);
  final String id;
  final String label;
  final IconData icon;
  final Color bg;
  final Color fg;
}

const _avatarOptions = <_AvatarOption>[
  _AvatarOption('initials', 'Initials', Icons.person, AppColors.skyBlue, AppColors.trustBlue),
  _AvatarOption('shield', 'Safety Shield', Icons.verified_user, AppColors.mintGreen, AppColors.deepGreen),
  _AvatarOption('family', 'Family', Icons.family_restroom, Color(0xFFE0F2FE), Color(0xFF0369A1)),
  _AvatarOption('car', 'Vehicle', Icons.directions_car, Color(0xFFDBEAFE), AppColors.deepBlue),
  _AvatarOption('leaf', 'Eco Green', Icons.eco, Color(0xFFDCFCE7), AppColors.safetyGreen),
];

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.controller});

  final SeatRightController controller;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _vehicleCtrl;
  late TextEditingController _addressCtrl;
  late TextEditingController _apiUrlCtrl;

  late String _region;
  late String _language;
  late String _photoAvatar;
  late bool _notifRecalls;
  late bool _notifMilestones;
  late bool _notifTips;
  late bool _notifRegulations;
  bool _saving = false;

  static const _regions = ['United States', 'European Union', 'India', 'Canada', 'Australia'];
  static const _languages = ['English', 'Spanish', 'French', 'Hindi', 'German'];

  @override
  void initState() {
    super.initState();
    final u = widget.controller.currentUser;
    _nameCtrl = TextEditingController(text: u?.name ?? '');
    _emailCtrl = TextEditingController(text: u?.email ?? '');
    _phoneCtrl = TextEditingController(text: u?.phone ?? '');
    _vehicleCtrl = TextEditingController(text: u?.vehicleModel ?? '');
    _addressCtrl = TextEditingController(text: u?.address ?? '');
    _apiUrlCtrl = TextEditingController(text: widget.controller.api.baseUrl);
    _region = _regions.contains(u?.region) ? u!.region : 'United States';
    _language = _languages.contains(u?.preferredLanguage) ? u!.preferredLanguage : 'English';
    _photoAvatar = u?.photoAvatar ?? 'initials';
    _notifRecalls = u?.notifRecalls ?? true;
    _notifMilestones = u?.notifMilestones ?? true;
    _notifTips = u?.notifTips ?? true;
    _notifRegulations = u?.notifRegulations ?? true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _vehicleCtrl.dispose();
    _addressCtrl.dispose();
    _apiUrlCtrl.dispose();
    super.dispose();
  }

  Widget _buildAvatarWidget(double radius) {
    final option = _avatarOptions.firstWhere(
      (a) => a.id == _photoAvatar,
      orElse: () => _avatarOptions.first,
    );
    if (option.id == 'initials') {
      final initial = (_nameCtrl.text.trim().isNotEmpty ? _nameCtrl.text.trim()[0] : 'P').toUpperCase();
      return CircleAvatar(
        radius: radius,
        backgroundColor: option.bg,
        child: Text(
          initial,
          style: TextStyle(fontSize: radius * 0.78, fontWeight: FontWeight.w800, color: option.fg),
        ),
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: option.bg,
      child: Icon(option.icon, size: radius * 0.95, color: option.fg),
    );
  }

  void _pickAvatar() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Choose Profile Photo', style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(
              'Select an avatar badge for your SeatRight parent profile.',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 14,
              runSpacing: 14,
              children: _avatarOptions.map((opt) {
                final selected = _photoAvatar == opt.id;
                return InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    setState(() => _photoAvatar = opt.id);
                    Navigator.pop(ctx);
                  },
                  child: Container(
                    width: 84,
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: selected ? AppColors.trustBlue : const Color(0xFFD2E0F0),
                        width: selected ? 2.2 : 1,
                      ),
                      color: selected ? AppColors.skyBlue.withValues(alpha: 0.4) : null,
                    ),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: opt.bg,
                          child: opt.id == 'initials'
                              ? Text(
                                  (_nameCtrl.text.trim().isNotEmpty ? _nameCtrl.text.trim()[0] : 'P').toUpperCase(),
                                  style: TextStyle(fontWeight: FontWeight.w800, color: opt.fg),
                                )
                              : Icon(opt.icon, color: opt.fg),
                        ),
                        const SizedBox(height: 6),
                        Text(opt.label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final err = await widget.controller.updateProfile(
      name: _nameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      vehicleModel: _vehicleCtrl.text.trim(),
      region: _region,
      phone: _phoneCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      preferredLanguage: _language,
      photoAvatar: _photoAvatar,
      notifRecalls: _notifRecalls,
      notifMilestones: _notifMilestones,
      notifTips: _notifTips,
      notifRegulations: _notifRegulations,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? 'Profile and preferences saved securely'),
        backgroundColor: err == null ? AppColors.safetyGreen : AppColors.alertRed,
      ),
    );
  }

  Future<void> _confirmDeleteAccount() async {
    final confirmCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.alertRed),
            SizedBox(width: 8),
            Text('Delete Account?'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This permanently deletes your parent account, saved child profiles, seat recommendations, and chat history. This action cannot be undone.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: confirmCtrl,
              decoration: const InputDecoration(
                labelText: 'Type DELETE to confirm',
                hintText: 'DELETE',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.alertRed),
            onPressed: () {
              final ok = confirmCtrl.text.trim().toUpperCase() == 'DELETE';
              Navigator.pop(ctx, ok);
            },
            child: const Text('Delete Permanently'),
          ),
        ],
      ),
    );
    confirmCtrl.dispose();
    if (confirmed == true) {
      await widget.controller.deleteAccount();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final user = c.currentUser;
    return ResponsiveContent(
      maxWidth: 760,
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            Text('Parent Profile Management', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
              'Manage your personal details, notification preferences, and account security.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 14),

            // Profile Header & Photo Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Stack(
                          children: [
                            _buildAvatarWidget(34),
                            Positioned(
                              right: -2,
                              bottom: -2,
                              child: Material(
                                color: AppColors.trustBlue,
                                shape: const CircleBorder(),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: _pickAvatar,
                                  child: const Padding(
                                    padding: EdgeInsets.all(6),
                                    child: Icon(Icons.camera_alt_rounded, size: 15, color: Colors.white),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(user?.name ?? 'Parent', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                              Text(user?.email ?? '', style: Theme.of(context).textTheme.bodySmall),
                              const SizedBox(height: 4),
                              TextButton.icon(
                                style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                                onPressed: _pickAvatar,
                                icon: const Icon(Icons.photo_camera_outlined, size: 16),
                                label: const Text('Change Profile Photo', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                              ),
                            ],
                          ),
                        ),
                        Chip(
                          label: Text(
                            (user?.role ?? 'parent').toUpperCase(),
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
                          ),
                          backgroundColor: user?.isAdmin == true
                              ? AppColors.skyBlue
                              : user?.isGuest == true
                                  ? AppColors.alertAmber.withValues(alpha: 0.18)
                                  : AppColors.mintGreen,
                        ),
                      ],
                    ),
                    if (user?.isGuest == true) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.alertAmber.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'You are exploring as a Guest. Sign out to create a full account and sync child profiles across devices.',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Personal Information Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Personal Information', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(labelText: 'Full Name', prefixIcon: Icon(Icons.person_outline)),
                      validator: (v) => (v == null || v.trim().length < 2) ? 'Enter your full name' : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Email Address', prefixIcon: Icon(Icons.email_outlined)),
                      validator: (v) => (v == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim()))
                          ? 'Enter a valid email address'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Mobile Number', prefixIcon: Icon(Icons.phone_outlined)),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _vehicleCtrl,
                      decoration: const InputDecoration(labelText: 'Primary Vehicle Model', prefixIcon: Icon(Icons.directions_car_outlined)),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _addressCtrl,
                      decoration: const InputDecoration(labelText: 'Street Address / City', prefixIcon: Icon(Icons.location_on_outlined)),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: _region,
                      decoration: const InputDecoration(labelText: 'Safety Regulation Region', prefixIcon: Icon(Icons.public)),
                      items: _regions.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                      onChanged: (v) => setState(() => _region = v ?? _region),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: _language,
                      decoration: const InputDecoration(labelText: 'Preferred Language', prefixIcon: Icon(Icons.translate_rounded)),
                      items: _languages.map((l) => DropdownMenuItem(value: l, child: Text(l))).toList(),
                      onChanged: (v) => setState(() => _language = v ?? _language),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Notification Preferences Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Notification Preferences', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(Icons.warning_amber_rounded, color: AppColors.alertAmber),
                      title: const Text('Recall & Safety Defect Alerts'),
                      subtitle: const Text('Immediate alerts matching your car-seat models'),
                      value: _notifRecalls,
                      onChanged: (v) => setState(() => _notifRecalls = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(Icons.child_care, color: AppColors.trustBlue),
                      title: const Text('Child Growth Milestones'),
                      subtitle: const Text('Reminders when approaching next seat stage'),
                      value: _notifMilestones,
                      onChanged: (v) => setState(() => _notifMilestones = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(Icons.lightbulb_outline, color: AppColors.safetyGreen),
                      title: const Text('Seasonal & Cabin Safety Tips'),
                      subtitle: const Text('Heat checks and winter-coat harness reminders'),
                      value: _notifTips,
                      onChanged: (v) => setState(() => _notifTips = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(Icons.gavel_outlined, color: Color(0xFF0284C7)),
                      title: const Text('Regulation Updates'),
                      subtitle: const Text('Changes to FMVSS, UN R129, or local laws'),
                      value: _notifRegulations,
                      onChanged: (v) => setState(() => _notifRegulations = v),
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed: _saving ? null : _saveProfile,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: _saving
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.save_outlined),
                      label: const Text('Save Profile & Preferences', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Account Settings Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Account Settings', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                        BackendStatusPill(online: c.isBackendOnline, onTap: c.checkHealthAndSync),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _apiUrlCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Server Base URL',
                        helperText: 'Web/Desktop: http://127.0.0.1:8000 • Android Emulator: http://10.0.2.2:8000',
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => c.updateBaseUrl(_apiUrlCtrl.text),
                      icon: const Icon(Icons.sync),
                      label: const Text('Connect & Sync Database'),
                    ),
                    const Divider(height: 24),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Dark Appearance'),
                      value: c.themeMode == ThemeMode.dark,
                      onChanged: (_) => c.toggleThemeMode(),
                    ),
                    const ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.verified_user_outlined, color: AppColors.safetyGreen),
                      title: Text('Security Status: Protected'),
                      subtitle: Text('PBKDF2-SHA256 hashed credentials & bearer session tokens'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Danger Zone: Delete Account & Sign Out
            Card(
              color: AppColors.alertRed.withValues(alpha: 0.04),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Danger Zone',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.alertRed),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Permanently delete your account and all saved child safety data.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _confirmDeleteAccount,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.alertRed,
                        side: const BorderSide(color: AppColors.alertRed),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      icon: const Icon(Icons.delete_forever_outlined),
                      label: const Text('Delete Account', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: c.logout,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.logout),
              label: const Text('Sign Out', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}
