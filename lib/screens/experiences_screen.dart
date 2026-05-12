import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../core/theme/app_theme.dart';
import '../providers/experience_provider.dart';
import '../providers/user_provider.dart';
import '../providers/opportunity_provider.dart';
import '../models/experience.dart';
import '../widgets/vc_card.dart';
import '../widgets/vc_empty_state.dart';

class ExperiencesScreen extends StatelessWidget {
  const ExperiencesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final experiences = context.watch<ExperienceProvider>().experiences;
    return Column(
      children: [
        _ShareBanner(),
        Expanded(
          child: experiences.isEmpty
              ? VCEmptyState(
                  icon: Icons.auto_stories_outlined,
                  title: 'No stories shared yet',
                  subtitle: 'Be the first to inspire the community!',
                  actionLabel: 'Share Your Story',
                  onAction: () => _ShareBanner._openDialog(context),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                      AppTheme.md, AppTheme.sm, AppTheme.md, AppTheme.lg),
                  itemCount: experiences.length,
                  itemBuilder: (_, i) =>
                      _ExperienceCard(experience: experiences[i]),
                ),
        ),
      ],
    );
  }
}

// ── Share banner ──────────────────────────────────────────────────────────────
class _ShareBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final expProvider = context.watch<ExperienceProvider>();
    final totalLikes =
        expProvider.experiences.fold(0, (sum, e) => sum + e.likes);

    return Container(
      margin: const EdgeInsets.all(AppTheme.md),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3B0764), Color(0xFF5B21B6), Color(0xFF7C3AED)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        boxShadow: AppTheme.shadowMd,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: Stack(
          children: [
            Positioned(
              right: -20, top: -20,
              child: Container(
                width: 100, height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.07),
                ),
              ),
            ),
            Positioned(
              right: 30, bottom: -30,
              child: Container(
                width: 70, height: 70,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.05),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppTheme.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('', style: TextStyle(fontSize: 20)),
                      const SizedBox(width: AppTheme.sm),
                      Text('Community Stories',
                          style: AppTheme.titleLarge.copyWith(color: Colors.white)),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => _openDialog(context),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 13, vertical: 7),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusFull),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.15),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.edit_rounded,
                                  size: 14, color: AppTheme.primary),
                              const SizedBox(width: 5),
                              Text('Share',
                                  style: AppTheme.labelMedium.copyWith(
                                      color: AppTheme.primary,
                                      fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Inspire others with your volunteering journey',
                    style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.70)),
                  ),
                  const SizedBox(height: AppTheme.sm),
                  Row(
                    children: [
                      _BannerStat(
                          value: '${expProvider.experiences.length}',
                          label: 'Stories'),
                      const SizedBox(width: AppTheme.sm),
                      _BannerStat(value: '$totalLikes', label: 'Total Likes'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static void _openDialog(BuildContext context,
      {String? prefilledOpportunity}) {
    final contentController = TextEditingController();
    String? selectedOpportunity = prefilledOpportunity;
    String? opportunityError;
    String? contentError;
    final opps = context.read<OpportunityProvider>().opportunities;
    final oppTitles = opps.map((o) => o.title).toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Container(
          decoration: BoxDecoration(
            color: AppTheme.cardBg,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(AppTheme.radiusXl)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                decoration: const BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.vertical(
                      top: Radius.circular(AppTheme.radiusXl)),
                ),
                child: Row(children: [
                  const Text('', style: TextStyle(fontSize: 20)),
                  const SizedBox(width: AppTheme.sm),
                  Text('Share Your Experience',
                      style: AppTheme.titleLarge.copyWith(color: Colors.white)),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ]),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                    20, 20, 20,
                    MediaQuery.of(ctx).viewInsets.bottom + 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      decoration: InputDecoration(
                        labelText: 'Related Opportunity',
                        prefixIcon: const Icon(Icons.event_note_outlined),
                        errorText: opportunityError,
                      ),
                      initialValue: selectedOpportunity,
                      items: oppTitles
                          .map((t) => DropdownMenuItem(
                              value: t,
                              child: Text(t, overflow: TextOverflow.ellipsis)))
                          .toList(),
                      onChanged: (v) =>
                          setState(() => selectedOpportunity = v),
                    ),
                    const SizedBox(height: AppTheme.md),
                    TextField(
                      controller: contentController,
                      maxLines: 5,
                      maxLength: 400,
                      decoration: InputDecoration(
                        labelText: 'Your story... (min 20 characters)',
                        alignLabelWithHint: true,
                        errorText: contentError,
                      ),
                    ),
                    const SizedBox(height: AppTheme.md),
                    Container(
                      decoration: BoxDecoration(
                        gradient: AppTheme.primaryGradient,
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                        boxShadow: AppTheme.shadowSm,
                      ),
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.send_rounded, size: 18),
                        label: const Text('Post Story'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          minimumSize: const Size(double.infinity, 50),
                          shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(AppTheme.radiusMd)),
                        ),
                        onPressed: () {
                          final content = contentController.text.trim();
                          setState(() {
                            opportunityError = selectedOpportunity == null
                                ? 'Please select an opportunity'
                                : null;
                            contentError = content.isEmpty
                                ? 'Please write your experience'
                                : content.length < 20
                                    ? 'Write at least 20 characters'
                                    : null;
                          });
                          if (opportunityError != null || contentError != null) { return; }

                          final name = context.read<UserProvider>().name;
                          context.read<ExperienceProvider>().addExperience(
                                authorName: name,
                                content: content,
                                opportunityTitle: selectedOpportunity!,
                              );
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Row(children: [
                                Text(''),
                                SizedBox(width: 8),
                                Text('Story shared with the community!'),
                              ]),
                              backgroundColor: AppTheme.primary,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BannerStat extends StatelessWidget {
  final String value, label;
  const _BannerStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: AppTheme.glassDecoration(
          color: Colors.white, opacity: 0.15, borderOpacity: 0.25, radius: 9),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w900)),
          const SizedBox(width: 5),
          Text(label,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7), fontSize: 11)),
        ],
      ),
    );
  }
}

// ── Experience card ───────────────────────────────────────────────────────────
class _ExperienceCard extends StatefulWidget {
  final Experience experience;
  const _ExperienceCard({required this.experience});

  @override
  State<_ExperienceCard> createState() => _ExperienceCardState();
}

class _ExperienceCardState extends State<_ExperienceCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _likeCtrl;
  late Animation<double> _likeScale;

  @override
  void initState() {
    super.initState();
    _likeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 220));
    _likeScale = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.45), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.45, end: 1.0), weight: 50),
    ]).animate(CurvedAnimation(parent: _likeCtrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _likeCtrl.dispose();
    super.dispose();
  }

  void _toggleLike() {
    _likeCtrl.forward(from: 0);
    context.read<ExperienceProvider>().toggleLike(widget.experience.id);
  }

  @override
  Widget build(BuildContext context) {
    final exp = widget.experience;
    final dateStr = DateFormat('MMM d, yyyy').format(exp.postedAt);
    final avatarColors = _avatarGradient(exp.authorName);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.md),
      child: VCCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Author row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: avatarColors,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: avatarColors[0].withValues(alpha: 0.3),
                        blurRadius: 8, offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      exp.authorName.isNotEmpty
                          ? exp.authorName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 19),
                    ),
                  ),
                ),
                const SizedBox(width: AppTheme.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(exp.authorName, style: AppTheme.titleMedium),
                      Text(dateStr,
                          style: AppTheme.bodyMedium.copyWith(fontSize: 11)),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryContainer,
                    borderRadius:
                        BorderRadius.circular(AppTheme.radiusFull),
                  ),
                  child: Text(
                    exp.opportunityTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.labelSmall.copyWith(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.md),

            // Story text with quote styling
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(14, AppTheme.sm, AppTheme.sm, AppTheme.sm),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                border: Border(
                  left: BorderSide(color: avatarColors[0], width: 3),
                ),
              ),
              child: Text(
                exp.content,
                style: AppTheme.bodyLarge.copyWith(
                  fontStyle: FontStyle.italic, height: 1.6,
                ),
              ),
            ),
            const SizedBox(height: AppTheme.sm),

            // Like button
            Row(
              children: [
                GestureDetector(
                  onTap: _toggleLike,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: exp.likedByMe
                          ? Colors.red.withValues(alpha: 0.1)
                          : AppTheme.surface,
                      borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                      border: Border.all(
                        color: exp.likedByMe
                            ? Colors.red.withValues(alpha: 0.3)
                            : AppTheme.divider,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ScaleTransition(
                          scale: _likeScale,
                          child: Icon(
                            exp.likedByMe ? Icons.favorite : Icons.favorite_border,
                            size: 18,
                            color: exp.likedByMe ? Colors.red : AppTheme.textHint,
                          ),
                        ),
                        const SizedBox(width: AppTheme.xs),
                        Text(
                          '${exp.likes}',
                          style: AppTheme.bodyMedium.copyWith(
                            color: exp.likedByMe ? Colors.red : AppTheme.textHint,
                            fontWeight: exp.likedByMe ? FontWeight.w700 : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                Text('Tap to like', style: AppTheme.labelSmall.copyWith(
                  color: AppTheme.textHint.withValues(alpha: 0.6),
                )),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static List<Color> _avatarGradient(String name) {
    const gradients = [
      [Color(0xFF5B21B6), Color(0xFF8B5CF6)],
      [Color(0xFFEC4899), Color(0xFFF97316)],
      [Color(0xFF0D9488), Color(0xFF2DD4BF)],
      [Color(0xFF16A34A), Color(0xFF22C55E)],
      [Color(0xFF2563EB), Color(0xFF60A5FA)],
      [Color(0xFFD97706), Color(0xFFFBBF24)],
      [Color(0xFFDC2626), Color(0xFFF87171)],
      [Color(0xFF7C3AED), Color(0xFFA78BFA)],
    ];
    if (name.isEmpty) return gradients[0];
    return gradients[name.codeUnitAt(0) % gradients.length];
  }
}
