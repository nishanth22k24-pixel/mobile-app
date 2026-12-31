import 'package:material_ui/material_ui.dart';

import '../providers/seatright_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/seatright_widgets.dart';

enum _AuthMode { signIn, signUp, phoneOtp, forgotPassword, resetPassword }

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.controller, required this.onAuthenticated});

  final SeatRightController controller;
  final VoidCallback onAuthenticated;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController(text: 'parent@seatright.app');
  final _passwordCtrl = TextEditingController(text: 'Parent123!');
  final _confirmPasswordCtrl = TextEditingController();
  final _vehicleCtrl = TextEditingController(text: 'Honda CR-V 2024');
  final _phoneCtrl = TextEditingController(text: '+1-555-0142');
  final _otpCtrl = TextEditingController();
  final _resetCodeCtrl = TextEditingController();
  final _newPasswordCtrl = TextEditingController();

  String _region = 'United States';
  _AuthMode _mode = _AuthMode.signIn;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _otpSent = false;
  String? _infoBanner;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    _vehicleCtrl.dispose();
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    _resetCodeCtrl.dispose();
    _newPasswordCtrl.dispose();
    super.dispose();
  }

  void _switchMode(_AuthMode mode) {
    setState(() {
      _mode = mode;
      _infoBanner = null;
      widget.controller.errorMessage = null;
      if (mode != _AuthMode.phoneOtp) {
        _otpSent = false;
      }
    });
  }

  String? _validateEmail(String? v) {
    final s = (v ?? '').trim();
    if (s.isEmpty) return 'Email address is required';
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s);
    return ok ? null : 'Enter a valid email address';
  }

  String? _validatePassword(String? v, {bool strong = false}) {
    final s = v ?? '';
    if (s.isEmpty) return 'Password is required';
    if (strong) {
      if (s.length < 8) return 'Use at least 8 characters';
      if (!RegExp(r'[A-Z]').hasMatch(s) || !RegExp(r'[0-9]').hasMatch(s)) {
        return 'Include an uppercase letter and a number';
      }
    } else if (s.length < 6) {
      return 'Minimum 6 characters';
    }
    return null;
  }

  String? _validatePhone(String? v) {
    final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.length < 7) return 'Enter a valid phone number (7+ digits)';
    return null;
  }

  Future<void> _handleSignInOrUp() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = _mode == _AuthMode.signUp
        ? await widget.controller.register(
            name: _nameCtrl.text.trim(),
            email: _emailCtrl.text.trim(),
            password: _passwordCtrl.text,
            vehicleModel: _vehicleCtrl.text.trim(),
            region: _region,
          )
        : await widget.controller.login(_emailCtrl.text.trim(), _passwordCtrl.text);
    if (ok && mounted) {
      widget.onAuthenticated();
    }
  }

  Future<void> _handleOAuth(String provider) async {
    setState(() => _infoBanner = null);
    final ok = await widget.controller.loginWithOAuth(provider);
    if (ok && mounted) {
      widget.onAuthenticated();
    }
  }

  Future<void> _handleSendOtp() async {
    if (_validatePhone(_phoneCtrl.text) != null) {
      _formKey.currentState!.validate();
      return;
    }
    final demoCode = await widget.controller.sendPhoneOtp(_phoneCtrl.text.trim());
    if (demoCode != null && mounted) {
      setState(() {
        _otpSent = true;
        _infoBanner = demoCode.isNotEmpty
            ? 'Verification code sent! Local demo OTP: $demoCode'
            : 'Verification code sent to ${_phoneCtrl.text.trim()}.';
      });
    }
  }

  Future<void> _handleVerifyOtp() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await widget.controller.verifyPhoneOtp(
      _phoneCtrl.text.trim(),
      _otpCtrl.text.trim(),
      name: _nameCtrl.text.trim().isEmpty ? 'SeatRight Parent' : _nameCtrl.text.trim(),
    );
    if (ok && mounted) {
      widget.onAuthenticated();
    }
  }

  Future<void> _handleForgotPassword() async {
    if (_validateEmail(_emailCtrl.text) != null) {
      _formKey.currentState!.validate();
      return;
    }
    final demoCode = await widget.controller.requestPasswordReset(_emailCtrl.text.trim());
    if (demoCode != null && mounted) {
      setState(() {
        _mode = _AuthMode.resetPassword;
        _infoBanner = demoCode.isNotEmpty
            ? 'Reset code sent! Local demo code: $demoCode'
            : 'Reset code sent to ${_emailCtrl.text.trim()}.';
      });
    }
  }

  Future<void> _handleResetPassword() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await widget.controller.resetPassword(
      email: _emailCtrl.text.trim(),
      code: _resetCodeCtrl.text.trim(),
      newPassword: _newPasswordCtrl.text,
    );
    if (ok && mounted) {
      setState(() {
        _passwordCtrl.text = _newPasswordCtrl.text;
        _newPasswordCtrl.clear();
        _confirmPasswordCtrl.clear();
        _resetCodeCtrl.clear();
        _mode = _AuthMode.signIn;
        _infoBanner = 'Password reset successfully! Please sign in with your new password.';
      });
    }
  }

  Future<void> _handleGuest() async {
    final ok = await widget.controller.continueAsGuest();
    if (ok && mounted) {
      widget.onAuthenticated();
    }
  }

  String get _headline => switch (_mode) {
        _AuthMode.signIn => 'Welcome back',
        _AuthMode.signUp => 'Create Parent Account',
        _AuthMode.phoneOtp => 'Phone OTP Verification',
        _AuthMode.forgotPassword => 'Forgot Password',
        _AuthMode.resetPassword => 'Reset Password',
      };

  String get _subtitle => switch (_mode) {
        _AuthMode.signIn => 'Sign in to manage child profiles, car-seat matches, and safety alerts.',
        _AuthMode.signUp => 'Register your family profile for personalized child car-seat protection.',
        _AuthMode.phoneOtp => 'Sign in securely using a one-time 6-digit verification code.',
        _AuthMode.forgotPassword => 'Enter your account email to receive a 6-digit password reset code.',
        _AuthMode.resetPassword => 'Enter the reset code and choose a strong new password.',
      };

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 12,
                          runSpacing: 8,
                          children: [
                            const BrandLogo(size: 40),
                            BackendStatusPill(
                              online: c.isBackendOnline,
                              onTap: () => c.checkHealthAndSync(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        // Mode switcher tabs for primary methods
                        if (_mode == _AuthMode.signIn || _mode == _AuthMode.signUp || _mode == _AuthMode.phoneOtp)
                          SegmentedButton<_AuthMode>(
                            segments: const [
                              ButtonSegment(value: _AuthMode.signIn, label: Text('Sign In')),
                              ButtonSegment(value: _AuthMode.signUp, label: Text('Sign Up')),
                              ButtonSegment(value: _AuthMode.phoneOtp, label: Text('Phone OTP')),
                            ],
                            selected: {_mode},
                            onSelectionChanged: (sel) => _switchMode(sel.first),
                            showSelectedIcon: false,
                          ),
                        const SizedBox(height: 16),
                        Text(
                          _headline,
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _subtitle,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                                fontSize: 13.5,
                              ),
                        ),
                        const SizedBox(height: 16),
                        if (_infoBanner != null) ...[
                          Container(
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: AppColors.mintGreen,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.safetyGreen.withValues(alpha: 0.35)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.check_circle_outline, color: AppColors.safetyGreen, size: 19),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _infoBanner!,
                                    style: const TextStyle(color: AppColors.deepGreen, fontWeight: FontWeight.w600, fontSize: 12.5),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (c.errorMessage != null) ...[
                          Container(
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: AppColors.alertRed.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.alertRed.withValues(alpha: 0.3)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.error_outline, color: AppColors.alertRed, size: 19),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    c.errorMessage!,
                                    style: const TextStyle(color: AppColors.alertRed, fontWeight: FontWeight.w600, fontSize: 12.5),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],

                        // Mode-specific forms
                        if (_mode == _AuthMode.signIn || _mode == _AuthMode.signUp) ...[
                          if (_mode == _AuthMode.signUp) ...[
                            TextFormField(
                              controller: _nameCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Full Name',
                                prefixIcon: Icon(Icons.person_outline),
                              ),
                              validator: (v) => (v == null || v.trim().length < 2) ? 'Enter your full name' : null,
                            ),
                            const SizedBox(height: 12),
                          ],
                          TextFormField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Email Address',
                              prefixIcon: Icon(Icons.email_outlined),
                            ),
                            validator: _validateEmail,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _passwordCtrl,
                            obscureText: _obscurePassword,
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                              ),
                            ),
                            validator: (v) => _validatePassword(v, strong: _mode == _AuthMode.signUp),
                          ),
                          if (_mode == _AuthMode.signIn)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: () => _switchMode(_AuthMode.forgotPassword),
                                child: const Text('Forgot password?'),
                              ),
                            ),
                          if (_mode == _AuthMode.signUp) ...[
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _confirmPasswordCtrl,
                              obscureText: _obscureConfirm,
                              decoration: InputDecoration(
                                labelText: 'Confirm Password',
                                prefixIcon: const Icon(Icons.lock_reset_outlined),
                                suffixIcon: IconButton(
                                  onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                                  icon: Icon(_obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                                ),
                              ),
                              validator: (v) => v != _passwordCtrl.text ? 'Passwords do not match' : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _vehicleCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Primary Vehicle Model',
                                prefixIcon: Icon(Icons.directions_car_outlined),
                              ),
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              initialValue: _region,
                              decoration: const InputDecoration(
                                labelText: 'Safety Regulation Region',
                                prefixIcon: Icon(Icons.public),
                              ),
                              items: const ['United States', 'European Union', 'India', 'Canada', 'Australia']
                                  .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                                  .toList(),
                              onChanged: (v) => setState(() => _region = v ?? 'United States'),
                            ),
                          ],
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            onPressed: c.isBusy ? null : _handleSignInOrUp,
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            icon: c.isBusy
                                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : Icon(_mode == _AuthMode.signUp ? Icons.person_add_alt_1 : Icons.login),
                            label: Text(
                              _mode == _AuthMode.signUp ? 'Create Account' : 'Sign In',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                            ),
                          ),
                        ] else if (_mode == _AuthMode.phoneOtp) ...[
                          TextFormField(
                            controller: _phoneCtrl,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Phone Number',
                              hintText: '+1-555-0142',
                              prefixIcon: Icon(Icons.phone_outlined),
                            ),
                            validator: _validatePhone,
                          ),
                          if (_otpSent) ...[
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _otpCtrl,
                              keyboardType: TextInputType.number,
                              maxLength: 6,
                              decoration: const InputDecoration(
                                labelText: '6-Digit Verification Code',
                                prefixIcon: Icon(Icons.pin_outlined),
                                counterText: '',
                              ),
                              validator: (v) => RegExp(r'^\d{6}$').hasMatch((v ?? '').trim()) ? null : 'Enter the 6-digit OTP',
                            ),
                          ],
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            onPressed: c.isBusy ? null : (_otpSent ? _handleVerifyOtp : _handleSendOtp),
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            icon: Icon(_otpSent ? Icons.verified_outlined : Icons.sms_outlined),
                            label: Text(_otpSent ? 'Verify & Sign In' : 'Send OTP Code'),
                          ),
                          if (_otpSent)
                            TextButton(
                              onPressed: _handleSendOtp,
                              child: const Text('Resend OTP'),
                            ),
                        ] else if (_mode == _AuthMode.forgotPassword) ...[
                          TextFormField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Account Email',
                              prefixIcon: Icon(Icons.email_outlined),
                            ),
                            validator: _validateEmail,
                          ),
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            onPressed: c.isBusy ? null : _handleForgotPassword,
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            icon: const Icon(Icons.mark_email_read_outlined),
                            label: const Text('Send Reset Code'),
                          ),
                          TextButton(
                            onPressed: () => _switchMode(_AuthMode.signIn),
                            child: const Text('Back to Sign In'),
                          ),
                        ] else if (_mode == _AuthMode.resetPassword) ...[
                          TextFormField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Account Email',
                              prefixIcon: Icon(Icons.email_outlined),
                            ),
                            validator: _validateEmail,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _resetCodeCtrl,
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            decoration: const InputDecoration(
                              labelText: '6-Digit Reset Code',
                              prefixIcon: Icon(Icons.pin_outlined),
                              counterText: '',
                            ),
                            validator: (v) => RegExp(r'^\d{6}$').hasMatch((v ?? '').trim()) ? null : 'Enter the 6-digit reset code',
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _newPasswordCtrl,
                            obscureText: _obscurePassword,
                            decoration: InputDecoration(
                              labelText: 'New Password',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                              ),
                            ),
                            validator: (v) => _validatePassword(v, strong: true),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _confirmPasswordCtrl,
                            obscureText: _obscureConfirm,
                            decoration: const InputDecoration(
                              labelText: 'Confirm New Password',
                              prefixIcon: Icon(Icons.lock_reset_outlined),
                            ),
                            validator: (v) => v != _newPasswordCtrl.text ? 'Passwords do not match' : null,
                          ),
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            onPressed: c.isBusy ? null : _handleResetPassword,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.safetyGreen,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            icon: const Icon(Icons.check_circle_outline),
                            label: const Text('Update Password'),
                          ),
                          TextButton(
                            onPressed: () => _switchMode(_AuthMode.signIn),
                            child: const Text('Back to Sign In'),
                          ),
                        ],

                        const SizedBox(height: 16),
                        const Row(
                          children: [
                            Expanded(child: Divider()),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 10),
                              child: Text('OR CONTINUE WITH', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF64748B))),
                            ),
                            Expanded(child: Divider()),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: c.isBusy ? null : () => _handleOAuth('google'),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                icon: const Icon(Icons.g_mobiledata_rounded, size: 24, color: AppColors.trustBlue),
                                label: const Text('Google', style: TextStyle(fontWeight: FontWeight.w700)),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: c.isBusy ? null : () => _handleOAuth('apple'),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                icon: const Icon(Icons.apple_rounded, size: 20),
                                label: const Text('Apple', style: TextStyle(fontWeight: FontWeight.w700)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: c.isBusy ? null : _handleGuest,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.deepGreen,
                            side: BorderSide(color: AppColors.safetyGreen.withValues(alpha: 0.45)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          icon: const Icon(Icons.explore_outlined, size: 19),
                          label: const Text('Continue as Guest', style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextButton(
                                onPressed: () => setState(() {
                                  _mode = _AuthMode.signIn;
                                  _emailCtrl.text = 'parent@seatright.app';
                                  _passwordCtrl.text = 'Parent123!';
                                }),
                                child: const Text('Demo Parent', style: TextStyle(fontSize: 12.5)),
                              ),
                            ),
                            Expanded(
                              child: TextButton(
                                onPressed: () => setState(() {
                                  _mode = _AuthMode.signIn;
                                  _emailCtrl.text = 'admin@seatright.app';
                                  _passwordCtrl.text = 'Admin123!';
                                }),
                                child: const Text('Demo Admin', style: TextStyle(fontSize: 12.5)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
