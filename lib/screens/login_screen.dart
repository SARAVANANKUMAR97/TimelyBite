import 'package:flutter/material.dart';

import '../core/store.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phone = TextEditingController();
  final _otp = TextEditingController();
  final _name = TextEditingController();
  final _email = TextEditingController(text: 'demo@timelybite.app');
  final _pass = TextEditingController(text: 'demo123');

  bool _emailMode = false;
  bool _register = false;
  bool _otpStep = false;
  bool _busy = false;
  String _city = 'Pune';
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _otp.dispose();
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _continuePhone() async {
    final p = _phone.text.trim();
    if (p.length < 10) {
      setState(() => _error = 'Enter a valid 10-digit mobile number.');
      return;
    }
    setState(() {
      _error = null;
      _otpStep = true;
    });
  }

  Future<void> _verifyOtp() async {
    if (_otp.text.trim().length < 4) {
      setState(() => _error = 'Enter the 4-digit OTP (e.g. 1234).');
      return;
    }
    await _demoLogin();
  }

  Future<void> _submitEmail() async {
    if (_email.text.trim().isEmpty || _pass.text.isEmpty || (_register && _name.text.trim().isEmpty)) {
      setState(() => _error = 'Please fill in all the fields.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_register) {
        await store.register(_name.text, _email.text, _pass.text, _city);
      } else {
        await store.signIn(_email.text, _pass.text);
      }
    } catch (e) {
      if (mounted) setState(() => _error = errText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _demoLogin() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await store.signInDemo();
    } catch (e) {
      if (mounted) setState(() => _error = errText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _serverDialog() async {
    final c = TextEditingController(text: store.api.baseUrl);
    final saved = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Server address'),
        content: TextField(controller: c, keyboardType: TextInputType.url),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Save')),
        ],
      ),
    );
    if (saved == true) {
      await store.api.setServer(c.text);
      if (mounted) setState(() {});
    }
    c.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Zomato-style Crimson Hero Collage Header
          Container(
            padding: const EdgeInsets.fromLTRB(20, 46, 20, 26),
            decoration: const BoxDecoration(
              gradient: AppColors.heroGradient,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const TimelyBiteLogo(size: 42, lightText: true),
                    const Spacer(),
                    InkWell(
                      onTap: _busy ? null : _demoLogin,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: Colors.black.withAlpha(65),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text('Skip', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: const FoodImage(
                          imageUrl: 'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?auto=format&fit=crop&w=500&q=80',
                          fallbackEmoji: '🍕',
                          height: 92,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: const FoodImage(
                          imageUrl: 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&w=500&q=80',
                          fallbackEmoji: '🍔',
                          height: 92,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: const FoodImage(
                          imageUrl: 'https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?auto=format&fit=crop&w=500&q=80',
                          fallbackEmoji: '🍚',
                          height: 92,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  "India's #1 Food Delivery\nand Dining App",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w900, height: 1.2),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
            child: Column(
              children: [
                const Row(
                  children: [
                    Expanded(child: Divider()),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text('Log in or sign up', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.muted, fontSize: 13)),
                    ),
                    Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: 18),

                if (!_emailMode && !_otpStep) ...[
                  // Zomato Phone Input Row
                  Row(
                    children: [
                      Container(
                        height: 50,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: const Row(
                          children: [
                            Text('🇮🇳', style: TextStyle(fontSize: 18)),
                            SizedBox(width: 6),
                            Text('+91', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                            Icon(Icons.arrow_drop_down, size: 18, color: AppColors.muted),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _phone,
                          keyboardType: TextInputType.phone,
                          maxLength: 10,
                          decoration: const InputDecoration(
                            counterText: '',
                            hintText: 'Enter Phone Number',
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(_error!, style: const TextStyle(color: AppColors.bad, fontWeight: FontWeight.w600, fontSize: 13)),
                  ],
                  const SizedBox(height: 16),
                  BigButton('Continue', onPressed: _continuePhone, loading: _busy),
                ] else if (_otpStep) ...[
                  Text(
                    'We have sent a verification code to +91 ${_phone.text}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.muted),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _otp,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 12),
                    decoration: const InputDecoration(counterText: '', hintText: '1 2 3 4'),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(_error!, style: const TextStyle(color: AppColors.bad, fontWeight: FontWeight.w600)),
                  ],
                  const SizedBox(height: 14),
                  BigButton('Verify & Continue', onPressed: _verifyOtp, loading: _busy),
                  TextButton(
                    onPressed: () => setState(() {
                      _otpStep = false;
                      _error = null;
                    }),
                    child: const Text('Change phone number'),
                  ),
                ] else ...[
                  if (_register) ...[
                    TextField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(prefixIcon: Icon(Icons.person_outline), hintText: 'Full name'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(prefixIcon: Icon(Icons.email_outlined), hintText: 'Email'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _pass,
                    obscureText: true,
                    decoration: const InputDecoration(prefixIcon: Icon(Icons.lock_outline), hintText: 'Password (6+ characters)'),
                  ),
                  if (_register) ...[
                    const SizedBox(height: 14),
                    const Align(alignment: Alignment.centerLeft, child: Text('Your city', style: TextStyle(fontWeight: FontWeight.w700))),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, children: [
                      for (final c in kCities)
                        ChoiceChip(label: Text(c), selected: _city == c, onSelected: (_) => setState(() => _city = c)),
                    ]),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(_error!, style: const TextStyle(color: AppColors.bad, fontWeight: FontWeight.w600)),
                  ],
                  const SizedBox(height: 16),
                  BigButton(_register ? 'Create account' : 'Sign in', onPressed: _submitEmail, loading: _busy),
                  TextButton(
                    onPressed: () => setState(() {
                      _register = !_register;
                      _error = null;
                    }),
                    child: Text(_register ? 'I already have an account' : 'New here? Create an account'),
                  ),
                ],

                const SizedBox(height: 18),
                const Row(
                  children: [
                    Expanded(child: Divider()),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text('or', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.muted)),
                    ),
                    Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: 16),

                // Social / Email / Demo Quick Auth Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _AuthCircleButton(
                      icon: Icons.g_mobiledata_rounded,
                      label: 'Google',
                      onTap: _busy ? null : _demoLogin,
                    ),
                    const SizedBox(width: 16),
                    _AuthCircleButton(
                      icon: _emailMode ? Icons.phone_android_rounded : Icons.email_outlined,
                      label: _emailMode ? 'Phone' : 'Email',
                      onTap: () => setState(() {
                        _emailMode = !_emailMode;
                        _otpStep = false;
                        _error = null;
                      }),
                    ),
                    const SizedBox(width: 16),
                    _AuthCircleButton(
                      icon: Icons.bolt_rounded,
                      label: 'Demo',
                      accent: true,
                      onTap: _busy ? null : _demoLogin,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text(
                  'By continuing, you agree to our\nTerms of Service · Privacy Policy · Content Policy',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted, fontSize: 11, height: 1.5),
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: _serverDialog,
                  child: Text('Server: ${store.api.baseUrl}', style: const TextStyle(color: AppColors.muted, fontSize: 11)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthCircleButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool accent;
  final VoidCallback? onTap;

  const _AuthCircleButton({
    required this.icon,
    required this.label,
    this.accent = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 72,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: accent ? AppColors.accentSoft : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accent ? AppColors.accent.withAlpha(80) : AppColors.line),
        ),
        child: Column(
          children: [
            Icon(icon, size: 24, color: accent ? AppColors.accent : AppColors.ink),
            const SizedBox(height: 3),
            Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: accent ? AppColors.accent : AppColors.ink)),
          ],
        ),
      ),
    );
  }
}
