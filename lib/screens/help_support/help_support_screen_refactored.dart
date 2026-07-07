import 'package:flutter/material.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/core/constants/app_constants.dart';
import 'package:smiley_toothy/core/extensions/responsive_extension.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';
import 'package:smiley_toothy/core/widgets/app_card.dart';
import 'package:smiley_toothy/custom_widgets/animate_on_open.dart';

class HelpSupportScreenRefactored extends StatefulWidget {
  const HelpSupportScreenRefactored({super.key});

  @override
  State<HelpSupportScreenRefactored> createState() =>
      _HelpSupportScreenRefactoredState();
}

class _HelpSupportScreenRefactoredState
    extends State<HelpSupportScreenRefactored> {
  int _expandedFaqIndex = -1;

  // FAQ data - extracted to constant
  static const List<Map<String, String>> _faqs = [
    {
      'question': 'How often should I replace my toothbrush?',
      'answer':
          'The American Dental Association recommends replacing your toothbrush every 3-4 months, or sooner if the bristles are frayed or worn.',
    },
    {
      'question': 'How does the app track my toothbrush?',
      'answer':
          'Simply tap "Start" when you get a new toothbrush. The app will automatically count down 90 days and remind you when it\'s time to replace it.',
    },
    {
      'question': 'Can I reset the timer?',
      'answer':
          'Yes! You can tap "Get New" or "Replace" to start a new 90-day cycle whenever you replace your toothbrush.',
    },
    {
      'question': 'What are the schedule reminders?',
      'answer':
          'You can set custom brushing schedules (morning, afternoon, evening) and the app will send notifications to remind you.',
    },
    {
      'question': 'How do I view my brushing history?',
      'answer':
          'Go to the Calendar tab to see your complete brushing history. You can tap any date to view details.',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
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
                horizontal: context.screenWidth * 0.05,
                vertical: context.screenHeight * 0.02,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(context),
                  SizedBox(height: context.screenHeight * 0.03),
                  _buildAppDetailsSection(context),
                  SizedBox(height: context.screenHeight * 0.03),
                  _buildFaqSection(context),
                  SizedBox(height: context.screenHeight * 0.03),
                  _buildSupportSection(context),
                  SizedBox(height: context.screenHeight * 0.03),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Build header with back button
  Widget _buildHeader(BuildContext context) {
    return AnimateOnOpen(
      delay: AppConstants.delayZero,
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Icon(
              Icons.arrow_back_rounded,
              color: kMainLoadingWhitContainerColor,
              size: context.screenWidth * 0.08,
            ),
          ),
          SizedBox(width: context.screenWidth * 0.04),
          Text(
            'Help & Support',
            style: TextStyle(
              color: kMainLoadingWhitContainerColor,
              fontSize: context.screenWidth * 0.06,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  /// Build app details section
  Widget _buildAppDetailsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimateOnOpen(
          delay: AppConstants.delay100,
          child: SectionTitle(title: 'App Details'),
        ),
        SizedBox(height: context.screenHeight * 0.015),
        AnimateOnOpen(
          delay: AppConstants.delay150,
          child: InfoCard(
            icon: Icons.info_rounded,
            title: 'App Name',
            subtitle: AppConstants.appName,
            iconSize: context.screenWidth * 0.06,
          ),
        ),
        SizedBox(height: context.screenHeight * 0.01),
        AnimateOnOpen(
          delay: AppConstants.delay200,
          child: InfoCard(
            icon: Icons.tag_rounded,
            title: 'Version',
            subtitle: AppConstants.appVersion,
            iconSize: context.screenWidth * 0.06,
          ),
        ),
        SizedBox(height: context.screenHeight * 0.01),
        AnimateOnOpen(
          delay: AppConstants.delay250,
          child: InfoCard(
            icon: Icons.calendar_today_rounded,
            title: 'Release Date',
            subtitle: AppConstants.releaseDate,
            iconSize: context.screenWidth * 0.06,
          ),
        ),
        SizedBox(height: context.screenHeight * 0.01),
        AnimateOnOpen(
          delay: AppConstants.delay300,
          child: InfoCard(
            icon: Icons.description_rounded,
            title: 'Description',
            subtitle: AppConstants.appDescription,
            iconSize: context.screenWidth * 0.06,
          ),
        ),
      ],
    );
  }

  /// Build FAQ section
  Widget _buildFaqSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimateOnOpen(
          delay: AppConstants.delay350,
          child: SectionTitle(title: 'Frequently Asked Questions'),
        ),
        SizedBox(height: context.screenHeight * 0.015),
        ..._buildFaqItems(context),
      ],
    );
  }

  /// Build individual FAQ items
  List<Widget> _buildFaqItems(BuildContext context) {
    return List.generate(
      _faqs.length,
      (index) => Padding(
        padding: EdgeInsets.only(bottom: context.screenHeight * 0.01),
        child: AnimateOnOpen(
          delay: Duration(milliseconds: 550 + (index * 50)),
          child: _FaqItemWidget(
            question: _faqs[index]['question']!,
            answer: _faqs[index]['answer']!,
            isExpanded: _expandedFaqIndex == index,
            onTap: () => setState(() {
              _expandedFaqIndex = _expandedFaqIndex == index ? -1 : index;
            }),
          ),
        ),
      ),
    );
  }

  /// Build support section
  Widget _buildSupportSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimateOnOpen(
          delay: AppConstants.delay400,
          child: SectionTitle(title: 'Support'),
        ),
        SizedBox(height: context.screenHeight * 0.015),
        AnimateOnOpen(
          delay: AppConstants.delay500,
          child: _SupportItemWidget(
            icon: Icons.email_rounded,
            title: 'Email Support',
            subtitle: AppConstants.supportEmail,
          ),
        ),
        SizedBox(height: context.screenHeight * 0.01),
        AnimateOnOpen(
          delay: AppConstants.delay550,
          child: _SupportItemWidget(
            icon: Icons.language_rounded,
            title: 'Website',
            subtitle: AppConstants.website,
          ),
        ),
        SizedBox(height: context.screenHeight * 0.01),
        AnimateOnOpen(
          delay: AppConstants.delay600,
          child: _SupportItemWidget(
            icon: Icons.privacy_tip_rounded,
            title: 'Privacy Policy',
            subtitle: 'View our privacy policy',
          ),
        ),
        SizedBox(height: context.screenHeight * 0.01),
        AnimateOnOpen(
          delay: AppConstants.delay650,
          child: _SupportItemWidget(
            icon: Icons.description_rounded,
            title: 'Terms & Conditions',
            subtitle: 'View our terms',
          ),
        ),
      ],
    );
  }
}

/// Reusable FAQ item widget
class _FaqItemWidget extends StatelessWidget {
  final String question;
  final String answer;
  final bool isExpanded;
  final VoidCallback onTap;

  const _FaqItemWidget({
    required this.question,
    required this.answer,
    required this.isExpanded,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppConstants.animationDuration,
        padding: EdgeInsets.all(AppConstants.spacingMedium),
        decoration: BoxDecoration(
          color: isExpanded
              ? Colors.white.withValues(alpha: 0.12)
              : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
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
                    style: const TextStyle(
                      color: kMainLoadingWhitContainerColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Icon(
                  isExpanded ? Icons.expand_less : Icons.expand_more,
                  color: kMainLoadingIndicatorYellowdark,
                ),
              ],
            ),
            if (isExpanded) ...[
              SizedBox(height: AppConstants.spacingMedium),
              Text(
                answer,
                style: TextStyle(
                  color: kMainLoadingWhitContainerColor.withValues(alpha: 0.8),
                  fontSize: 12,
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

/// Reusable support item widget
class _SupportItemWidget extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _SupportItemWidget({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          Icon(
            icon,
            color: kMainLoadingIndicatorYellowdark,
            size: context.screenWidth * 0.06,
          ),
          SizedBox(width: AppConstants.spacingMedium),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: kMainLoadingWhitContainerColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: AppConstants.spacingSmall),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: kMainLoadingWhitContainerColor.withValues(alpha: 0.7),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.arrow_forward_rounded,
            color: kMainLoadingIndicatorYellowdark,
            size: context.screenWidth * 0.05,
          ),
        ],
      ),
    );
  }
}
