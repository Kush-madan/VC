import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/auth_repository.dart';
import '../../widgets/vc_blob_bg.dart';
import '../../widgets/vc_button.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> with SingleTickerProviderStateMixin {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  String? _nameError, _emailError, _passError;
  late AnimationController _animCtrl;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..forward();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _animCtrl.dispose();
    super.dispose();
  }

  double get _passwordStrength {
    final p = _passCtrl.text;
    if (p.isEmpty) return 0;
    double s = 0;
    if (p.length >= 6) s += 0.25;
    if (p.length >= 10) s += 0.25;
    if (RegExp(r'[A-Z]').hasMatch(p)) s += 0.25;
    if (RegExp(r'[0-9!@#\$%^&*]').hasMatch(p)) s += 0.25;
    return s;
  }

  Color get _strengthColor {
    if (_passwordStrength <= 0.25) return AppTheme.error;
    if (_passwordStrength <= 0.5) return AppTheme.warning;
    if (_passwordStrength <= 0.75) return AppTheme.accent;
    return AppTheme.success;
  }

  String get _strengthLabel {
    if (_passwordStrength <= 0.25) return 'Weak';
    if (_passwordStrength <= 0.5) return 'Fair';
    if (_passwordStrength <= 0.75) return 'Good';
    return 'Strong';
  }

  Future<void> _signup() async {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    final emailValid = RegExp(r'^[^@]+@[^@]+\.[^@]{2,}$').hasMatch(email);
    setState(() {
      _nameError = name.length < 2 ? 'Enter your full name (min 2 characters)' : null;
      _emailError = !emailValid ? 'Enter a valid email address' : null;
      _passError = pass.length < 6 ? 'Password must be at least 6 characters' : null;
    });
    if (_nameError != null || _emailError != null || _passError != null) return;
    setState(() => _loading = true);
    try {
      await context.read<AuthRepository>().signUp(name, email, pass);
      if (mounted) Navigator.pop(context);
    } on Exception catch (e) {
      final msg = e.toString().contains('email-already-in-use')
          ? 'This email is already registered.'
          : 'Signup failed. Please try again.';
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(msg), backgroundColor: AppTheme.error));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fade = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    final slide = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const VCBlobBg(),
          SafeArea(
            child: Column(
              children: [
                // Custom app bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(
                    children: [
                      IconButton(
                          icon: const Icon(Icons.arrow_back_rounded,
                              color: Colors.white),
                          onPressed: () => Navigator.pop(context)),
                      Text('Create Account',
                          style:
                              AppTheme.titleLarge.copyWith(color: Colors.white)),
                    ],
                  ),
                ),
                // Form panel
                Expanded(
                  child: FadeTransition(
                    opacity: fade,
                    child: SlideTransition(
                      position: slide,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppTheme.cardBg,
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(28)),
                          border: Border(
                              top: BorderSide(
                                  color: AppTheme.divider, width: 1)),
                        ),
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(AppTheme.lg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 8),
                              Text('Join the community',
                                  style: AppTheme.headlineMedium
                                      .copyWith(color: AppTheme.textPrimary)),
                              const SizedBox(height: AppTheme.xs),
                              Text('Start making a difference today.',
                                  style: AppTheme.bodyMedium
                                      .copyWith(color: AppTheme.textSecondary)),
                              const SizedBox(height: AppTheme.xl),
                              TextField(
                                controller: _nameCtrl,
                                decoration: InputDecoration(
                                    labelText: 'Full Name',
                                    prefixIcon:
                                        const Icon(Icons.person_outlined),
                                    errorText: _nameError),
                                textCapitalization: TextCapitalization.words,
                              ),
                              const SizedBox(height: AppTheme.md),
                              TextField(
                                controller: _emailCtrl,
                                keyboardType: TextInputType.emailAddress,
                                decoration: InputDecoration(
                                    labelText: 'Email',
                                    prefixIcon:
                                        const Icon(Icons.email_outlined),
                                    errorText: _emailError),
                              ),
                              const SizedBox(height: AppTheme.md),
                              TextField(
                                controller: _passCtrl,
                                obscureText: _obscure,
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  labelText: 'Password (min 6 chars)',
                                  prefixIcon: const Icon(Icons.lock_outlined),
                                  errorText: _passError,
                                  suffixIcon: IconButton(
                                    icon: Icon(_obscure
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined),
                                    onPressed: () =>
                                        setState(() => _obscure = !_obscure),
                                  ),
                                ),
                              ),
                              if (_passCtrl.text.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(4),
                                        child: LinearProgressIndicator(
                                          value: _passwordStrength,
                                          backgroundColor: AppTheme.divider,
                                          color: _strengthColor,
                                          minHeight: 4,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(_strengthLabel,
                                        style: AppTheme.labelSmall.copyWith(
                                            color: _strengthColor,
                                            fontWeight: FontWeight.w700)),
                                  ],
                                ),
                              ],
                              const SizedBox(height: AppTheme.xl),
                              VCButton(
                                  label: 'Create Account',
                                  loading: _loading,
                                  onPressed: _signup,
                                  fullWidth: true),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
