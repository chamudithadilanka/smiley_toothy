import 'package:flutter/material.dart';
import 'package:smiley_toothy/custom_widgets/animate_on_open.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/models/user_model.dart';
import 'package:smiley_toothy/screens/register_screen/register_screen.dart';
import 'package:smiley_toothy/screens/health_dashboard/health_dashboard_screen.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/l10n/translations.dart';
import 'package:smiley_toothy/service/hive_service.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  // ── Logout: clear user data and navigate to register ──
  void _logout(BuildContext context) {
    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: kMainLoadingIndicatorYellowdark,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text(
              'Logout',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            content: const Text('Are you sure you want to logout?'),
            actions: [
              // Cancel
              Container(
                width: 100,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text('Cancel', style: TextStyle(color: Colors.white)),
                ),
              ),
              // Confirm logout
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  // Clear user from Hive
                  HivService.userBox.delete('currentUser');
                  // Navigate to register, remove all previous routes
                  Navigator.of(ctx).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const RegisterScreen()),
                    (_) => false,
                  );
                },
                child: const Text('Logout'),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Get current user from Hive
    final UserModel? user = HivService.getUser();

    return Scaffold(
      // ── App-wide blue RadialGradient background ──
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: RadialGradient(
            colors: [
              kMainBackgroundBlueNormal,
              kMainBackgroundBlueDark,
              kMainBackgroundBlueDark,
            ],
            radius: 1.2,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              children: [
                // ── Header: avatar + name + email ──
                _ProfileHeader(user: user),

                // ── Content: cards + logout ──
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Section: Personal Information ──
                      _SectionTitle(title: localization.t('personal_information')),
                      const SizedBox(height: 10),
                      _InfoCard(
                        items: [
                          _InfoItem(
                            icon: Icons.person_rounded,
                            label: localization.t('first_name'),
                            value: user?.name ?? '—',
                          ),
                          _InfoItem(
                            icon: Icons.person_outline_rounded,
                            label: localization.t('last_name'),
                            value: user?.lastName ?? '—',
                          ),
                          _InfoItem(
                            icon: Icons.cake_rounded,
                            label: localization.t('age'),
                            value: user != null ? '${user.age} years' : '—',
                            isLast: true,
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // ── Section: Account Details ──
                      _SectionTitle(title: localization.t('account_details')),
                      const SizedBox(height: 10),
                      _InfoCard(
                        items: [
                          _InfoItem(
                            icon: Icons.wc_rounded,
                            label: 'Gender',
                            value: user?.gender ?? '—',
                          ),
                          _InfoItem(
                            icon: Icons.verified_user_rounded,
                            label: 'Account Status',
                            value: 'Active ✓',
                            valueColor: const Color(0xFF69FF47),
                            isLast: true,
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // ── Section: Dental Tracker ──
                      _SectionTitle(title: localization.t('dental_tracker')),
                      const SizedBox(height: 10),
                      _DentalStatsCard(),

                      const SizedBox(height: 20),

                      // ── Section: Health Analysis ──
                      _SectionTitle(title: localization.t('health_analysis')),
                      const SizedBox(height: 10),
                      AnimateOnOpen(
                        beginOffset: const Offset(0, 0.05),
                        child: GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const HealthDashboardScreen(),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.green.withValues(alpha: 0.2),
                                  Colors.teal.withValues(alpha: 0.15),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: Colors.green.withValues(alpha: 0.4),
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: Colors.green.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(
                                    Icons.health_and_safety_rounded,
                                    color: Colors.greenAccent,
                                    size: 26,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        localization.t('dental_health_score'),
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        localization.t('ai_health_analysis'),
                                        style: TextStyle(
                                          color: Colors.white.withValues(alpha: 0.6),
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  color: Colors.white.withValues(alpha: 0.5),
                                  size: 18,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // ── Section: Language Settings ──
                      _SectionTitle(title: localization.t('language')),
                      const SizedBox(height: 10),
                      _LanguageSelector(),

                      const SizedBox(height: 32),

                      // ── Logout Button ──
                      AnimateOnOpen(
                        beginOffset: const Offset(0, 0.08), // slide from bottom
                        child: _LogoutButton(onTap: () => _logout(context)),
                      ),

                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════
// HEADER — avatar, name, email on blue background
// ══════════════════════════════════════════════════
class _ProfileHeader extends StatelessWidget {
  final UserModel? user;
  const _ProfileHeader({required this.user});

  @override
  Widget build(BuildContext context) {
    final firstName = user?.name.split(' ').first ?? 'User';

    return Column(
      children: [
        const SizedBox(height: 22),
        // Screen title
        AnimateOnOpen(
          beginOffset: const Offset(0, -0.08), // slide from top
          child: Text(
            'My Profile',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 32,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
        ),

        const SizedBox(height: 22),

        // Avatar circle with yellow border
        AnimateOnOpen(
          beginOffset: const Offset(-0.08, 0), // slide from left
          child: Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.12),
              border: Border.all(
                color: kMainLoadingIndicatorYellowdark,
                width: 3,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipOval(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Image.asset(
                  avatarAssetForIndex(HivService.getAvatarIndex()),
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Greeting name
        Text(
          'Hello, $firstName! 👋',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: 6),

        // Full name
        Text(
          user?.fullName ?? '',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 13,
            fontWeight: FontWeight.w400,
          ),
        ),

        const SizedBox(height: 20),

        // Quick stat chips row
        AnimateOnOpen(
          beginOffset: const Offset(0.08, 0), // slide from right
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _StatChip(label: '${user?.age ?? 0}', sublabel: 'Age'),
              const SizedBox(width: 12),
              _StatChip(label: user?.gender ?? '—', sublabel: 'Gender'),
              const SizedBox(width: 12),
              _StatChip(
                label: '${HivService.brushDaysRemaining()}',
                sublabel: 'Days left',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Small stat chip in header ──
class _StatChip extends StatelessWidget {
  final String label;
  final String sublabel;
  const _StatChip({required this.label, required this.sublabel});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sublabel,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.65),
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════
// SECTION TITLE — white text with yellow left bar
// ══════════════════════════════════════════════════
class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: kMainLoadingIndicatorYellowdark,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.9),
            fontSize: 14,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }
}

// ══════════════════════════════════════════════════
// INFO CARD — white card on blue background
// ══════════════════════════════════════════════════
class _InfoCard extends StatelessWidget {
  final List<_InfoItem> items;
  const _InfoCard({required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(children: items),
    );
  }
}

// ══════════════════════════════════════════════════
// INFO ITEM — row inside the info card
// ══════════════════════════════════════════════════
class _InfoItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isLast;
  final Color? valueColor;

  const _InfoItem({
    required this.icon,
    required this.label,
    required this.value,
    this.isLast = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              // Icon bubble
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 14),
              // Label + Value
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.55),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      value,
                      style: TextStyle(
                        color: valueColor ?? Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // Divider (not on last item)
        if (!isLast)
          Divider(
            height: 1,
            thickness: 1,
            color: Colors.white.withValues(alpha: 0.1),
            indent: 70,
          ),
      ],
    );
  }
}

// ══════════════════════════════════════════════════
// DENTAL STATS CARD — yellow progress bar on white card
// ══════════════════════════════════════════════════
class _DentalStatsCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final daysRemaining = HivService.brushDaysRemaining();
    final progress = HivService.brushProgress();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: kMainLoadingWhitContainerColor,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title row
          Row(
            children: [
              const Text(
                '🦷  Toothbrush Tracker',
                style: TextStyle(
                  color: Color(0xFF0048F5),
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              // Days-left badge
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: kMainBackgroundBlueNormal.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$daysRemaining days left',
                  style: TextStyle(
                    color: kMainBackgroundBlueDark,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Sub-label
          Text(
            'Replace brush every 90 days',
            style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
          ),

          const SizedBox(height: 10),

          // Yellow progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(
                kMainLoadingIndicatorYellowdark,
              ),
            ),
          ),

          const SizedBox(height: 8),

          // Percentage
          Text(
            '${(progress * 100).toStringAsFixed(0)}% used',
            style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════
// LOGOUT BUTTON
// ══════════════════════════════════════════════════
class _LogoutButton extends StatelessWidget {
  final VoidCallback onTap;
  const _LogoutButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.redAccent.withValues(alpha: 0.2),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Icon bubble
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.redAccent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.logout_rounded,
                color: Colors.redAccent,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              localization.t('logout'),
              style: TextStyle(
                color: Colors.redAccent,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════
// LANGUAGE SELECTOR
// ══════════════════════════════════════════════════
class _LanguageSelector extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: localization,
      builder: (context, _) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.2),
              width: 1,
            ),
          ),
          child: Column(
            children: AppTranslations.supportedLanguages.map((lang) {
              final isSelected = localization.currentLanguage == lang;
              final isLast = lang == AppTranslations.supportedLanguages.last;

              return GestureDetector(
                onTap: () => localization.setLanguage(lang),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? kMainLoadingIndicatorYellowdark.withValues(alpha: 0.2)
                        : Colors.transparent,
                    border: isLast
                        ? null
                        : Border(
                            bottom: BorderSide(
                              color: Colors.white.withValues(alpha: 0.1),
                              width: 1,
                            ),
                          ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? kMainLoadingIndicatorYellowdark.withValues(alpha: 0.2)
                              : Colors.white.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.language_rounded,
                          color: isSelected
                              ? kMainLoadingIndicatorYellowdark
                              : Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          AppTranslations.getLanguageName(lang),
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.white70,
                            fontSize: 15,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                      ),
                      if (isSelected)
                        Icon(
                          Icons.check_circle,
                          color: kMainLoadingIndicatorYellowdark,
                          size: 22,
                        )
                      else
                        Icon(
                          Icons.radio_button_unchecked,
                          color: Colors.white.withValues(alpha: 0.3),
                          size: 22,
                        ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }
}
