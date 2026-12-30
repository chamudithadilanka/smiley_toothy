import 'package:flutter/material.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/custom_widgets/animate_on_open.dart';

class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> {
  int _expandedIndex = -1;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final sw = size.width;
    final sh = size.height;

    return Scaffold(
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
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: sw * 0.05,
                vertical: sh * 0.02,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Header ──
                  AnimateOnOpen(
                    delay: Duration.zero,
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Icon(
                            Icons.arrow_back_rounded,
                            color: kMainLoadingWhitContainerColor,
                            size: sw * 0.08,
                          ),
                        ),
                        SizedBox(width: sw * 0.04),
                        Text(
                          localization.t('help_support'),
                          style: TextStyle(
                            color: kMainLoadingWhitContainerColor,
                            fontSize: sw * 0.06,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: sh * 0.03),

                  // ── App Details Section ──
                  AnimateOnOpen(
                    delay: const Duration(milliseconds: 100),
                    child: _SectionTitle(
                      title: localization.t('app_details'),
                      sw: sw,
                    ),
                  ),

                  SizedBox(height: sh * 0.015),

                  AnimateOnOpen(
                    delay: const Duration(milliseconds: 150),
                    child: _InfoCard(
                      icon: Icons.info_rounded,
                      title: localization.t('app_title'),
                      subtitle: 'Smiley Toothy',
                      sw: sw,
                    ),
                  ),

                  SizedBox(height: sh * 0.01),

                  AnimateOnOpen(
                    delay: const Duration(milliseconds: 200),
                    child: _InfoCard(
                      icon: Icons.tag_rounded,
                      title: localization.t('version'),
                      subtitle: 'v1.0.0',
                      sw: sw,
                    ),
                  ),

                  SizedBox(height: sh * 0.01),

                  AnimateOnOpen(
                    delay: const Duration(milliseconds: 250),
                    child: _InfoCard(
                      icon: Icons.calendar_today_rounded,
                      title: localization.t('release'),
                      subtitle: localization.t('release_month'),
                      sw: sw,
                    ),
                  ),

                  SizedBox(height: sh * 0.01),

                  AnimateOnOpen(
                    delay: const Duration(milliseconds: 300),
                    child: _InfoCard(
                      icon: Icons.description_rounded,
                      title: localization.t('description'),
                      subtitle: localization.t('about_app'),
                      sw: sw,
                    ),
                  ),

                  SizedBox(height: sh * 0.03),

                  // ── FAQ Section ──
                  AnimateOnOpen(
                    delay: const Duration(milliseconds: 350),
                    child: _SectionTitle(
                      title: localization.t('faq'),
                      sw: sw,
                    ),
                  ),

                  SizedBox(height: sh * 0.015),

                  ..._buildFAQItems(sw, sh),

                  SizedBox(height: sh * 0.03),

                  // ── Support Section ──
                  AnimateOnOpen(
                    delay: const Duration(milliseconds: 500),
                    child: _SectionTitle(
                      title: localization.t('support'),
                      sw: sw,
                    ),
                  ),

                  SizedBox(height: sh * 0.015),

                  AnimateOnOpen(
                    delay: const Duration(milliseconds: 550),
                    child: _SupportCard(
                      icon: Icons.email_rounded,
                      title: localization.t('email_help'),
                      subtitle: 'support@smileytoothy.com',
                      sw: sw,
                    ),
                  ),

                  SizedBox(height: sh * 0.01),

                  AnimateOnOpen(
                    delay: const Duration(milliseconds: 600),
                    child: _SupportCard(
                      icon: Icons.language_rounded,
                      title: localization.t('website'),
                      subtitle: 'www.smileytoothy.com',
                      sw: sw,
                    ),
                  ),

                  SizedBox(height: sh * 0.01),

                  AnimateOnOpen(
                    delay: const Duration(milliseconds: 650),
                    child: InkWell(
                      onTap: () => showDialog<void>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          scrollable: true,
                          title: Text(ctx.tr('privacy')),
                          content: Text(
                            '${ctx.tr('routine_privacy')}\n\n${ctx.tr('ad_disclosure')}',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: Text(MaterialLocalizations.of(ctx).closeButtonLabel),
                            ),
                          ],
                        ),
                      ),
                      child: _SupportCard(
                        icon: Icons.privacy_tip_rounded,
                        title: localization.t('privacy'),
                        subtitle: localization.t('view_privacy'),
                        sw: sw,
                      ),
                    ),
                  ),

                  SizedBox(height: sh * 0.01),

                  AnimateOnOpen(
                    delay: const Duration(milliseconds: 700),
                    child: _SupportCard(
                      icon: Icons.description_rounded,
                      title: localization.t('terms'),
                      subtitle: localization.t('view_terms'),
                      sw: sw,
                    ),
                  ),

                  SizedBox(height: sh * 0.03),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildFAQItems(double sw, double sh) {
    final faqs = [
      {
        'question': localization.t('faq_replace'),
        'answer': localization.t('faq_replace_body'),
      },
      {
        'question': localization.t('faq_track'),
        'answer': localization.t('faq_track_body'),
      },
      {
        'question': localization.t('faq_reset'),
        'answer': localization.t('faq_reset_body'),
      },
      {
        'question': localization.t('faq_schedule'),
        'answer': localization.t('faq_schedule_body'),
      },
      {
        'question': localization.t('faq_history'),
        'answer': localization.t('faq_history_body'),
      },
    ];

    return List.generate(
      faqs.length,
      (index) => Padding(
        padding: EdgeInsets.only(bottom: sh * 0.01),
        child: AnimateOnOpen(
          delay: Duration(milliseconds: 550 + (index * 50)),
          child: _FAQItem(
            question: faqs[index]['question']!,
            answer: faqs[index]['answer']!,
            isExpanded: _expandedIndex == index,
            onTap: () {
              setState(() {
                _expandedIndex = _expandedIndex == index ? -1 : index;
              });
            },
            sw: sw,
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final double sw;

  const _SectionTitle({
    required this.title,
    required this.sw,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        color: kMainLoadingIndicatorYellowdark,
        fontSize: sw * 0.05,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final double sw;

  const _InfoCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.sw,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(sw * 0.04),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: kMainLoadingIndicatorYellowdark,
            size: sw * 0.06,
          ),
          SizedBox(width: sw * 0.04),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: kMainLoadingWhitContainerColor.withValues(alpha: 0.7),
                    fontSize: sw * 0.03,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: sw * 0.01),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: kMainLoadingWhitContainerColor,
                    fontSize: sw * 0.035,
                    fontWeight: FontWeight.w600,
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

class _FAQItem extends StatelessWidget {
  final String question;
  final String answer;
  final bool isExpanded;
  final VoidCallback onTap;
  final double sw;

  const _FAQItem({
    required this.question,
    required this.answer,
    required this.isExpanded,
    required this.onTap,
    required this.sw,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: EdgeInsets.all(sw * 0.04),
        decoration: BoxDecoration(
          color: isExpanded
              ? Colors.white.withValues(alpha: 0.12)
              : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isExpanded
                ? kMainLoadingIndicatorYellowdark.withValues(alpha: 0.5)
                : Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    question,
                    style: TextStyle(
                      color: kMainLoadingWhitContainerColor,
                      fontSize: sw * 0.035,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Icon(
                  isExpanded ? Icons.expand_less : Icons.expand_more,
                  color: kMainLoadingIndicatorYellowdark,
                  size: sw * 0.06,
                ),
              ],
            ),
            if (isExpanded) ...[
              SizedBox(height: sw * 0.03),
              Text(
                answer,
                style: TextStyle(
                  color: kMainLoadingWhitContainerColor.withValues(alpha: 0.8),
                  fontSize: sw * 0.032,
                  height: 1.5,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SupportCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final double sw;

  const _SupportCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.sw,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(sw * 0.04),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: kMainLoadingIndicatorYellowdark,
            size: sw * 0.06,
          ),
          SizedBox(width: sw * 0.04),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: kMainLoadingWhitContainerColor,
                    fontSize: sw * 0.035,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: sw * 0.01),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: kMainLoadingWhitContainerColor.withValues(alpha: 0.7),
                    fontSize: sw * 0.03,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.arrow_forward_rounded,
            color: kMainLoadingIndicatorYellowdark,
            size: sw * 0.05,
          ),
        ],
      ),
    );
  }
}
