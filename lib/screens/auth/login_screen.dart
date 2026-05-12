import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/auth_repository.dart';
import '../../providers/user_provider.dart';
import '../../widgets/vc_blob_bg.dart';
import '../../widgets/vc_button.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  String? _error;
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..forward();
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _animCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    final emailValid = RegExp(r'^[^@]+@[^@]+\.[^@]{2,}$').hasMatch(email);
    if (!emailValid || pass.isEmpty) {
      setState(() => _error = 'Please enter a valid email and password.');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await context.read<AuthRepository>().signIn(email, pass);
    } on Exception catch (e) {
      setState(() => _error = _friendly(e.toString()));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _friendly(String raw) {
    if (raw.contains('user-not-found')) return 'No account found for this email.';
    if (raw.contains('wrong-password')) return 'Incorrect password. Try again.';
    if (raw.contains('network-request-failed')) return 'No internet connection.';
    return 'Login failed. Please try again.';
  }

  void _loginAsGuest() {
    context.read<UserProvider>().localAuth('Guest', 'guest@volunteer.app');
  }

  void _showAdminLoginSheet() {
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String? error;
    bool obscure = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => _AdminSheet(
          title: 'Admin Login',
          subtitle: 'Sign in to your admin account',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Admin email',
                  prefixIcon: Icon(Icons.admin_panel_settings_outlined),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: passCtrl,
                obscureText: obscure,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outlined),
                  errorText: error,
                  suffixIcon: IconButton(
                    icon: Icon(obscure
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined),
                    onPressed: () => setState(() => obscure = !obscure),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _SheetButton(
                label: 'Sign In as Admin',
                onPressed: () {
                  final name = context
                      .read<UserProvider>()
                      .verifyAdminCredentials(emailCtrl.text.trim(), passCtrl.text);
                  if (name != null) {
                    Navigator.pop(ctx);
                    context.read<UserProvider>().adminLoginWith(name, emailCtrl.text.trim());
                  } else {
                    setState(() => error = 'Invalid admin credentials');
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAdminSignUpSheet() {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    String? nameErr, emailErr, passErr, codeErr;
    bool obscure = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => _AdminSheet(
          title: 'Admin Sign Up',
          subtitle: 'Create a new admin account',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: 'Full Name',
                  prefixIcon: const Icon(Icons.person_outline),
                  errorText: nameErr,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'Email',
                  prefixIcon: const Icon(Icons.email_outlined),
                  errorText: emailErr,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: passCtrl,
                obscureText: obscure,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outlined),
                  errorText: passErr,
                  suffixIcon: IconButton(
                    icon: Icon(obscure
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined),
                    onPressed: () => setState(() => obscure = !obscure),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: codeCtrl,
                decoration: InputDecoration(
                  labelText: 'Admin Code',
                  prefixIcon: const Icon(Icons.vpn_key_outlined),
                  errorText: codeErr,
                ),
              ),
              const SizedBox(height: 20),
              _SheetButton(
                label: 'Create Admin Account',
                onPressed: () {
                  final name = nameCtrl.text.trim();
                  final email = emailCtrl.text.trim();
                  final pass = passCtrl.text;
                  final code = codeCtrl.text.trim();
                  final emailOk =
                      RegExp(r'^[^@]+@[^@]+\.[^@]{2,}$').hasMatch(email);
                  setState(() {
                    nameErr = name.length < 2 ? 'Enter your full name' : null;
                    emailErr = !emailOk ? 'Enter a valid email' : null;
                    passErr = pass.length < 6 ? 'Min 6 characters' : null;
                    codeErr = code.isEmpty ? 'Enter the admin code' : null;
                  });
                  if (nameErr != null || emailErr != null ||
                      passErr != null || codeErr != null) {
                    return;
                  }
                  final err = context.read<UserProvider>().registerAdmin(
                    name: name, email: email, password: pass, adminCode: code,
                  );
                  if (err != null) {
                    setState(() => codeErr = err);
                    return;
                  }
                  Navigator.pop(ctx);
                  context.read<UserProvider>().adminLoginWith(name, email);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const VCBlobBg(),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppTheme.lg),
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: SlideTransition(
                    position: _slideAnim,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Logo
                        Container(
                          width: 90, height: 90,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.10),
                            border: Border.all(
                                color: AppTheme.primary.withValues(alpha: 0.4),
                                width: 1.5),
                            boxShadow: [
                              BoxShadow(
                                  color: AppTheme.primary.withValues(alpha: 0.3),
                                  blurRadius: 30)
                            ],
                          ),
                          child: const Icon(
                            Icons.volunteer_activism_rounded,
                            size: 44,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text('Welcome back',
                            style: AppTheme.displayLarge.copyWith(color: Colors.white)),
                        const SizedBox(height: 6),
                        Text('Sign in to continue volunteering',
                            style: AppTheme.bodyMedium.copyWith(
                                color: Colors.white.withValues(alpha: 0.6))),
                        const SizedBox(height: 32),
                        // Form card
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: AppTheme.cardBg,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                                color: AppTheme.divider, width: 1),
                            boxShadow: AppTheme.cardShadow(),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (_error != null) _ErrorBanner(error: _error!),
                              TextField(
                                controller: _emailCtrl,
                                keyboardType: TextInputType.emailAddress,
                                decoration: const InputDecoration(
                                    labelText: 'Email',
                                    prefixIcon: Icon(Icons.email_outlined)),
                              ),
                              const SizedBox(height: AppTheme.md),
                              TextField(
                                controller: _passCtrl,
                                obscureText: _obscure,
                                decoration: InputDecoration(
                                  labelText: 'Password',
                                  prefixIcon: const Icon(Icons.lock_outlined),
                                  suffixIcon: IconButton(
                                    icon: Icon(_obscure
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined),
                                    onPressed: () =>
                                        setState(() => _obscure = !_obscure),
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppTheme.lg),
                              VCButton(
                                  label: 'Sign In',
                                  loading: _loading,
                                  onPressed: _login,
                                  fullWidth: true),
                              const SizedBox(height: AppTheme.md),
                              Center(
                                child: TextButton(
                                  onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) =>
                                              const SignupScreen())),
                                  child: Text(
                                    "Don't have an account? Sign up",
                                    style: AppTheme.bodyMedium.copyWith(
                                        color: AppTheme.primary),
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppTheme.md),
                              Row(children: [
                                const Expanded(child: Divider()),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  child: Text('or',
                                      style: AppTheme.bodyMedium.copyWith(
                                          color: AppTheme.textHint)),
                                ),
                                const Expanded(child: Divider()),
                              ]),
                              const SizedBox(height: AppTheme.md),
                              Row(children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    icon: const Icon(Icons.person_outline, size: 16),
                                    label: const Text('Guest'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppTheme.textSecondary,
                                      side: BorderSide(
                                          color: AppTheme.divider, width: 1.5),
                                      shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12)),
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                    ),
                                    onPressed: _loginAsGuest,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    icon: const Icon(Icons.shield_outlined, size: 16),
                                    label: const Text('Admin Login'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppTheme.primary,
                                      side: BorderSide(
                                          color: AppTheme.primary.withValues(alpha: 0.5),
                                          width: 1.5),
                                      shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12)),
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                    ),
                                    onPressed: _showAdminLoginSheet,
                                  ),
                                ),
                              ]),
                              const SizedBox(height: 6),
                              Center(
                                child: TextButton.icon(
                                  icon: const Icon(Icons.person_add_outlined, size: 13),
                                  label: const Text('Register as Admin'),
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppTheme.textHint,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                  ),
                                  onPressed: _showAdminSignUpSheet,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String error;
  const _ErrorBanner({required this.error});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.md),
      margin: const EdgeInsets.only(bottom: AppTheme.md),
      decoration: BoxDecoration(
        color: AppTheme.error.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppTheme.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppTheme.error, size: 18),
          const SizedBox(width: AppTheme.sm),
          Expanded(
              child: Text(error,
                  style: AppTheme.bodyMedium.copyWith(color: AppTheme.error))),
        ],
      ),
    );
  }
}

// ── Admin bottom sheet wrapper ─────────────────────────────────────────────────
class _AdminSheet extends StatelessWidget {
  final String title, subtitle;
  final Widget child;
  const _AdminSheet({required this.title, required this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
            decoration: const BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(title,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white70),
                  onPressed: () => Navigator.pop(context),
                ),
              ]),
              const SizedBox(height: 4),
              Text(subtitle,
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75), fontSize: 13)),
            ]),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
                24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
            child: child,
          ),
        ],
      ),
    );
  }
}

// ── Gradient submit button inside sheet ───────────────────────────────────────
class _SheetButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  const _SheetButton({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: Container(
        decoration: BoxDecoration(
          gradient: AppTheme.primaryGradient,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primary.withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: onPressed,
          child: Text(label,
              style: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white)),
        ),
      ),
    );
  }
}
