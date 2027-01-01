import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import '../l10n/localization_service.dart';

class PrivacyNotice extends StatelessWidget {
  const PrivacyNotice({super.key});

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(context.tr('routine_privacy')),
      const SizedBox(height: 12),
      Text(context.tr('privacy_details')),
      const SizedBox(height: 12),
      Text(context.tr('ad_disclosure')),
      const SizedBox(height: 12),
      const SelectableText(AppConstants.supportEmail),
    ],
  );
}
