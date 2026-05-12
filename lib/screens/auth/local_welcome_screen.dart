import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/auth_repository.dart';
import '../../providers/user_provider.dart';
import '../../widgets/vc_blob_bg.dart';

class LocalWelcomeScreen extends StatefulWidget {
  const LocalWelcomeScreen({super.key});
  @override
  State<LocalWelcomeScreen> createState() => _LocalWelcomeScreenState();
}

class _LocalWelcomeScreenState extends State<LocalWelcomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  late final Animation<Offset> _slideAnim = Tween<Offset>(
    begin: const Offset(0, 0.18),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));

  late final Animation<double> _fadeAnim =
      CurvedAnimation(parent: _ctrl, curve: const Interval(0, 0.7, curve: Curves.easeOut));

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFF080C1E),
        body: Stack(
          children: [
            // Full-screen animated blob background
            const Positioned.fill(child: VCBlobBg()),

            // Content over the blob
            SafeArea(
              child: Column(
                children: [
                  // Upper area — brand + hero + stats
                  Expanded(
                    child: FadeTransition(
                      opacity: _fadeAnim,
                      child: SlideTransition(
                        position: _slideAnim,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Brand — top left
                              Row(children: [
                                _VCLogo(),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Volunteer',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.2,
                                        )),
                                    Text('Connect',
                                        style: TextStyle(
                                          color: Colors.white.withValues(alpha: 0.70),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                        )),
                                  ],
                                ),
                              ]),

                              const SizedBox(height: 44),

                              // Hero copy
                              const Text(
                                'Make every\nhour count.',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 38,
                                  fontWeight: FontWeight.w800,
                                  height: 1.08,
                                  letterSpacing: -1.0,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'Find local opportunities, log your impact, and connect with causes you care about.',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.75),
                                  fontSize: 13.5,
                                  height: 1.55,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),

                              const Spacer(),

                              // Stats row — no border box, just spaced numbers
                              Row(children: [
                                _StatCol('12k+', 'Volunteers'),
                                _StatCol('480', 'Causes'),
                                _StatCol('90k', 'Hours logged'),
                              ]),

                              const SizedBox(height: 20),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                                  _ActionPanel(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── VCLogo mark ───────────────────────────────────────────────────────────────
class _VCLogo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.white.withValues(alpha: 0.40)),
      ),
      child: const Icon(Icons.volunteer_activism_rounded, color: Colors.white, size: 22),
    );
  }
}

// ── Stats column ──────────────────────────────────────────────────────────────
class _StatCol extends StatelessWidget {
  final String value, label;
  const _StatCol(this.value, this.label);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              )),
          Text(label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.65),
                fontSize: 11,
                fontWeight: FontWeight.w500,
              )),
        ],
      ),
    );
  }
}

// ── Bottom CTA panel ──────────────────────────────────────────────────────────
class _ActionPanel extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF080C1E).withValues(alpha: 0.85),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.10), width: 0.5),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Volunteer sign-up / sign-in ───────────────────────────────────
            _PrimaryButton(
              label: 'Create Account',
              onPressed: () => _showSignUpSheet(context),
            ),
            const SizedBox(height: 10),
            _SecondaryButton(
              label: 'Sign In',
              onPressed: () => _showSignInSheet(context),
            ),
            const SizedBox(height: 10),
            // ── Guest + Admin side by side ────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: _GhostButton(
                    label: 'Guest',
                    icon: Icons.person_outline,
                    onPressed: () => context.read<UserProvider>().localAuth(
                      'Guest', 'guest@volunteer.app',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _GhostButton(
                    label: 'Admin Login',
                    icon: Icons.shield_outlined,
                    color: AppTheme.blue300,
                    onPressed: () => _showAdminLoginSheet(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            // ── Admin sign-up small link ──────────────────────────────────────
            Center(
              child: TextButton.icon(
                onPressed: () => _showAdminSignUpSheet(context),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white.withValues(alpha: 0.45),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(Icons.person_add_outlined, size: 13),
                label: const Text('Register as Admin',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSignUpSheet(BuildContext context) {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String? nameErr, emailErr;
    bool obscure = true;
    bool loading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => _Sheet(
          title: 'Get Started',
          subtitle: 'Create your volunteer account',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Field(controller: nameCtrl, label: 'Full Name',
                  icon: Icons.person_outline, errorText: nameErr),
              const SizedBox(height: 14),
              _Field(controller: emailCtrl, label: 'Email',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress, errorText: emailErr),
              const SizedBox(height: 14),
              TextField(
                controller: passCtrl,
                obscureText: obscure,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outlined),
                  suffixIcon: IconButton(
                    icon: Icon(obscure
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined),
                    onPressed: () => setState(() => obscure = !obscure),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              _GradientButton(
                label: 'Sign up',
                loading: loading,
                onPressed: () async {
                  final name = nameCtrl.text.trim();
                  final email = emailCtrl.text.trim();
                  final emailOk =
                      RegExp(r'^[^@]+@[^@]+\.[^@]{2,}$').hasMatch(email);
                  setState(() {
                    nameErr = name.length < 2 ? 'Enter your full name' : null;
                    emailErr = !emailOk ? 'Enter a valid email' : null;
                  });
                  if (nameErr != null || emailErr != null) return;

                  if (kUseFirebase) {
                    setState(() => loading = true);
                    try {
                      await context
                          .read<AuthRepository>()
                          .signUp(name, email, passCtrl.text);
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        context.read<UserProvider>().localAuth(name, email);
                      }
                    } catch (e) {
                      if (ctx.mounted) {
                        setState(() {
                          loading = false;
                          emailErr = e.toString().contains('email-already-in-use')
                              ? 'Email already registered'
                              : 'Sign up failed. Try again.';
                        });
                      }
                    }
                  } else {
                    Navigator.pop(ctx);
                    context.read<UserProvider>().localAuth(name, email);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSignInSheet(BuildContext context) {
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String? emailErr;
    bool obscure = true;
    bool loading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => _Sheet(
          title: 'Welcome back',
          subtitle: 'Sign in to continue volunteering',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Field(
                controller: emailCtrl,
                label: 'Email',
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                errorText: emailErr,
              ),
              const SizedBox(height: 14),
              TextField(
                controller: passCtrl,
                obscureText: obscure,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outlined),
                  suffixIcon: IconButton(
                    icon: Icon(obscure
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined),
                    onPressed: () => setState(() => obscure = !obscure),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              _GradientButton(
                label: 'Sign in',
                loading: loading,
                onPressed: () async {
                  final email = emailCtrl.text.trim();
                  final emailOk =
                      RegExp(r'^[^@]+@[^@]+\.[^@]{2,}$').hasMatch(email);
                  setState(() {
                    emailErr = !emailOk ? 'Enter a valid email' : null;
                  });
                  if (emailErr != null) return;

                  if (kUseFirebase) {
                    setState(() => loading = true);
                    try {
                      final cred = await context
                          .read<AuthRepository>()
                          .signIn(email, passCtrl.text);
                      final fbName = cred.user?.displayName ??
                          (email.split('@').first.isNotEmpty
                              ? email.split('@').first[0].toUpperCase() +
                                  (email.split('@').first.length > 1
                                      ? email.split('@').first.substring(1)
                                      : '')
                              : 'User');
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        context.read<UserProvider>().localAuth(fbName, email);
                      }
                    } catch (e) {
                      if (ctx.mounted) {
                        setState(() {
                          loading = false;
                          final msg = e.toString();
                          emailErr = (msg.contains('user-not-found') ||
                                  msg.contains('wrong-password') ||
                                  msg.contains('invalid-credential'))
                              ? 'Invalid email or password'
                              : 'Sign in failed. Check your connection.';
                        });
                      }
                    }
                  } else {
                    Navigator.pop(ctx);
                    final namePart = email.split('@').first;
                    final derivedName = namePart.isNotEmpty
                        ? namePart[0].toUpperCase() +
                            (namePart.length > 1 ? namePart.substring(1) : '')
                        : 'User';
                    context.read<UserProvider>().localAuth(derivedName, email);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAdminLoginSheet(BuildContext context) {
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String? error;
    bool obscure = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => _Sheet(
          title: 'Admin Login',
          subtitle: 'Sign in to your admin account',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Field(
                controller: emailCtrl,
                label: 'Admin email',
                icon: Icons.admin_panel_settings_outlined,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 14),
              TextField(
                controller: passCtrl,
                obscureText: obscure,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outlined),
                  suffixIcon: IconButton(
                    icon: Icon(obscure
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined),
                    onPressed: () => setState(() => obscure = !obscure),
                  ),
                  errorText: error,
                ),
              ),
              const SizedBox(height: 20),
              _GradientButton(
                label: 'Sign In as Admin',
                onPressed: () {
                  final email = emailCtrl.text.trim();
                  final pass = passCtrl.text;
                  final name =
                      context.read<UserProvider>().verifyAdminCredentials(email, pass);
                  if (name != null) {
                    Navigator.pop(ctx);
                    context.read<UserProvider>().adminLoginWith(name, email);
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

  void _showAdminSignUpSheet(BuildContext context) {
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
        builder: (ctx, setState) => _Sheet(
          title: 'Admin Sign Up',
          subtitle: 'Create a new admin account',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Field(
                controller: nameCtrl,
                label: 'Full Name',
                icon: Icons.person_outline,
                errorText: nameErr,
              ),
              const SizedBox(height: 14),
              _Field(
                controller: emailCtrl,
                label: 'Email',
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                errorText: emailErr,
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
              _Field(
                controller: codeCtrl,
                label: 'Admin Code',
                icon: Icons.vpn_key_outlined,
                errorText: codeErr,
              ),
              const SizedBox(height: 20),
              _GradientButton(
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

                  final error = context.read<UserProvider>().registerAdmin(
                    name: name,
                    email: email,
                    password: pass,
                    adminCode: code,
                  );
                  if (error != null) {
                    setState(() => codeErr = error);
                    return;
                  }
                  Navigator.pop(ctx);
                  // Immediately log in as the newly created admin
                  context.read<UserProvider>().adminLoginWith(name, email);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Primary button ────────────────────────────────────────────────────────────
class _PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  const _PrimaryButton({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.primary,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primary.withValues(alpha: 0.55),
              blurRadius: 22,
              spreadRadius: -6,
              offset: const Offset(0, 8),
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
                fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white,
              )),
        ),
      ),
    );
  }
}

// ── Secondary button ──────────────────────────────────────────────────────────
class _SecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  const _SecondaryButton({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          side: BorderSide(color: Colors.white.withValues(alpha: 0.35), width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        onPressed: onPressed,
        child: Text(label,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

// ── Ghost button (Guest / Admin Login) ───────────────────────────────────────
class _GhostButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;
  const _GhostButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          side: BorderSide(color: color.withValues(alpha: 0.35), width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        onPressed: onPressed,
        icon: Icon(icon, size: 16),
        label: Text(label,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

// ── Sheet wrapper ─────────────────────────────────────────────────────────────
class _Sheet extends StatelessWidget {
  final String title, subtitle;
  final Widget child;
  const _Sheet({required this.title, required this.child, this.subtitle = ''});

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
          // Gradient header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
            decoration: const BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        )),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70),
                    onPressed: () => Navigator.pop(context),
                  ),
                ]),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(subtitle,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 13,
                      )),
                ],
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            child: child,
          ),
        ],
      ),
    );
  }
}

// ── Gradient CTA button (inside sheets) ───────────────────────────────────────
class _GradientButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final bool loading;
  const _GradientButton({required this.label, required this.onPressed, this.loading = false});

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
          onPressed: loading ? null : onPressed,
          child: loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2.5,
                  ),
                )
              : Text(label,
                  style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white,
                  )),
        ),
      ),
    );
  }
}

// ── Text field helper ─────────────────────────────────────────────────────────
class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;
  final String? errorText;
  const _Field({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        errorText: errorText,
      ),
    );
  }
}
