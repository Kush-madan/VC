import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../providers/user_provider.dart';
import '../widgets/vc_blob_bg.dart';

const _kCauses = [
  ('Food & Hunger', Icons.restaurant_outlined, Color(0xFFE65100)),
  ('Environment', Icons.eco_outlined, Color(0xFF2E7D32)),
  ('Education', Icons.menu_book_outlined, Color(0xFF1565C0)),
  ('Elderly Care', Icons.elderly_outlined, Color(0xFFC62828)),
  ('Animal Welfare', Icons.pets_outlined, Color(0xFF6A1B9A)),
  ('Health & Wellness', Icons.local_hospital_outlined, Color(0xFF00695C)),
];

class CauseCompassScreen extends StatefulWidget {
  const CauseCompassScreen({super.key});

  @override
  State<CauseCompassScreen> createState() => _CauseCompassScreenState();
}

class _CauseCompassScreenState extends State<CauseCompassScreen> {
  final _ctrl = PageController();
  int _page = 0;
  final Set<String> _selected = {};

  void _next() {
    if (_page < 2) {
      _ctrl.nextPage(
          duration: const Duration(milliseconds: 400), curve: Curves.easeInOut);
    } else {
      _finish();
    }
  }

  void _finish() {
    final tags = _selected.isEmpty
        ? _kCauses.map((c) => c.$1).toList()
        : _selected.toList();
    context.read<UserProvider>().saveCauseCompassTags(tags);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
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
            child: Column(
              children: [
                // Skip button
                Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12, right: 16),
                    child: TextButton(
                      onPressed: _finish,
                      child: Text('Skip',
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.5),
                              fontSize: 14)),
                    ),
                  ),
                ),

                // Pages
                Expanded(
                  child: PageView(
                    controller: _ctrl,
                    onPageChanged: (i) => setState(() => _page = i),
                    children: [
                      _WelcomePage(onNext: _next),
                      _FeaturesPage(onNext: _next),
                      _CausesPage(
                        selected: _selected,
                        onToggle: (cause) =>
                            setState(() => _selected.contains(cause)
                                ? _selected.remove(cause)
                                : _selected.add(cause)),
                        onFinish: _finish,
                      ),
                    ],
                  ),
                ),

                // Page indicator
                Padding(
                  padding: const EdgeInsets.only(bottom: 32),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      3,
                      (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: _page == i ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _page == i
                              ? AppTheme.primary
                              : Colors.white.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(4),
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

// ── Page 1: Welcome — matches Cause Compass design ───────────────────────────
class _WelcomePage extends StatelessWidget {
  final VoidCallback onNext;
  const _WelcomePage({required this.onNext});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Illustration — nested circles matching design
          SizedBox(
            width: 180, height: 180,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Outer circle
                Container(
                  width: 180, height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                ),
                // Middle circle
                Container(
                  width: 130, height: 130,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.14),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.20), width: 1),
                  ),
                ),
                // Inner circle with icon
                Container(
                  width: 85, height: 85,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.20),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.30), width: 1.5),
                    boxShadow: [BoxShadow(
                      color: AppTheme.primary.withValues(alpha: 0.4),
                      blurRadius: 30, spreadRadius: 5,
                    )],
                  ),
                  child: const Icon(Icons.explore_rounded, size: 40, color: Colors.white),
                ),
                // Small decorative orbs around the edge
                Positioned(top: 22, right: 18,
                  child: Container(width: 14, height: 14,
                    decoration: BoxDecoration(shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.35))),
                ),
                Positioned(bottom: 28, left: 12,
                  child: Container(width: 10, height: 10,
                    decoration: BoxDecoration(shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.25))),
                ),
              ],
            ),
          ),
          const SizedBox(height: 36),
          // "CAUSE COMPASS" label
          Text(
            'CAUSE COMPASS',
            style: TextStyle(
              fontSize: 11, fontWeight: FontWeight.w800,
              color: Colors.white.withValues(alpha: 0.65),
              letterSpacing: 2.5,
            ),
          ),
          const SizedBox(height: 12),
          // Main heading
          Text(
            'Find your\nvolunteer fit',
            textAlign: TextAlign.center,
            style: AppTheme.displayLarge.copyWith(
              color: Colors.white, fontSize: 30, letterSpacing: -0.5, height: 1.15,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            "We'll help you discover causes and\nopportunities that match what you care about.",
            textAlign: TextAlign.center,
            style: AppTheme.bodyLarge.copyWith(
              color: Colors.white.withValues(alpha: 0.65),
              height: 1.55, fontSize: 14,
            ),
          ),
          const SizedBox(height: 52),
          _NextButton(label: 'Get started →', onTap: onNext),
        ],
      ),
    );
  }
}

// ── Page 2: Features ──────────────────────────────────────────────────────────
class _FeaturesPage extends StatelessWidget {
  final VoidCallback onNext;
  const _FeaturesPage({required this.onNext});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Everything you need\nto make an impact',
              style: AppTheme.headlineMedium.copyWith(
                  color: Colors.white, fontSize: 24, height: 1.3)),
          const SizedBox(height: 36),
          _FeatureTile(
            icon: Icons.search_rounded,
            color: const Color(0xFF5C4DB1),
            title: 'Find Opportunities',
            subtitle:
                'Browse local events matched to your interests with smart filtering.',
          ),
          const SizedBox(height: 16),
          _FeatureTile(
            icon: Icons.timer_outlined,
            color: const Color(0xFF1565C0),
            title: 'Track Your Hours',
            subtitle:
                'Log your time, earn badges, and see your weekly progress at a glance.',
          ),
          const SizedBox(height: 16),
          _FeatureTile(
            icon: Icons.chat_bubble_outline_rounded,
            color: const Color(0xFF2E7D32),
            title: 'Connect & Communicate',
            subtitle:
                'Message organizers directly and share your stories with the community.',
          ),
          const SizedBox(height: 48),
          _NextButton(label: 'Choose Your Causes', onTap: onNext),
        ],
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  const _FeatureTile(
      {required this.icon,
      required this.color,
      required this.title,
      required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, size: 26, color: Colors.white),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: AppTheme.titleMedium.copyWith(color: Colors.white)),
              const SizedBox(height: 4),
              Text(subtitle,
                  style: AppTheme.bodyMedium.copyWith(
                      color: Colors.white.withValues(alpha: 0.55),
                      height: 1.4)),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Page 3: Cause selection ───────────────────────────────────────────────────
class _CausesPage extends StatelessWidget {
  final Set<String> selected;
  final void Function(String) onToggle;
  final VoidCallback onFinish;

  const _CausesPage(
      {required this.selected,
      required this.onToggle,
      required this.onFinish});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Pick causes you\ncare about',
              style: AppTheme.headlineMedium.copyWith(
                  color: Colors.white, fontSize: 24, height: 1.3)),
          const SizedBox(height: 8),
          Text('Tap to select — we\'ll personalise your feed. Skip to see all.',
              style: AppTheme.bodyMedium
                  .copyWith(color: Colors.white.withValues(alpha: 0.5))),
          const SizedBox(height: 28),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _kCauses.map((c) {
              final name = c.$1;
              final icon = c.$2;
              final color = c.$3;
              final isSelected = selected.contains(name);
              return GestureDetector(
                onTap: () => onToggle(name),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? color.withValues(alpha: 0.35)
                        : Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? color.withValues(alpha: 0.7)
                          : Colors.white.withValues(alpha: 0.12),
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 18, color: Colors.white),
                      const SizedBox(width: 8),
                      Text(name,
                          style: AppTheme.titleMedium.copyWith(
                            color: isSelected
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.7),
                          )),
                      if (isSelected) ...[
                        const SizedBox(width: 6),
                        Icon(Icons.check_circle,
                            size: 16, color: color.withValues(alpha: 0.9)),
                      ],
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 40),
          _NextButton(
            label: selected.isEmpty ? 'See All Opportunities' : 'Get Started',
            onTap: onFinish,
          ),
        ],
      ),
    );
  }
}

// ── Shared next button ────────────────────────────────────────────────────────
class _NextButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _NextButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primary,
          foregroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: 0,
        ),
        onPressed: onTap,
        child: Text(label,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ),
    );
  }
}
