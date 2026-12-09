import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/app_buttons.dart';
import '../../ui/widgets/press_feedback.dart';

/// How to stop a Samsung phone from putting CarVitals to sleep, which can delay
/// or drop scheduled reminders.
class BatteryHelpScreen extends StatelessWidget {
  const BatteryHelpScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute<void>(builder: (_) => const BatteryHelpScreen());

  static const List<(String, String)> _steps = [
    (
      'Let CarVitals run in the background',
      'Open CarVitals settings below, tap Battery, and choose Unrestricted.',
    ),
    (
      'Keep it out of deep sleep',
      'In the phone\'s Settings, open Battery, then Background usage limits. '
          'Make sure CarVitals is not under Sleeping apps or Deep sleeping '
          'apps. Add it to Never auto sleeping apps.',
    ),
    (
      'Allow notifications',
      'In CarVitals settings, tap Notifications and make sure they are on, '
          'including Service reminders and Mileage updates.',
    ),
    (
      'Check it works',
      'In CarVitals, go to Settings and tap Send a test notification, then '
          'lock the phone. It should arrive within a few minutes.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screenSide,
            AppSpace.detailTop,
            AppSpace.screenSide,
            24,
          ),
          children: [
            PressFeedback(
              onTap: () => Navigator.of(context).maybePop(),
              child: Container(
                constraints: const BoxConstraints(minHeight: AppSpace.minTap),
                alignment: Alignment.centerLeft,
                child: Text('Back', style: AppText.link),
              ),
            ),
            Semantics(
              header: true,
              child: Text('Samsung battery setup', style: AppText.detailTitle),
            ),
            const SizedBox(height: 6),
            Text(
              'Samsung phones put apps they think are idle to sleep to save '
              'battery. A sleeping app\'s reminders can arrive late or not at '
              'all. These steps take a minute. Menu names can differ slightly '
              'between One UI versions.',
              style: AppText.body,
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < _steps.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    border: Border.all(
                      color: AppColors.border,
                      width: AppSpace.borderWidth,
                    ),
                    borderRadius:
                        BorderRadius.circular(AppSpace.listCardRadius),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${i + 1}. ${_steps[i].$1}', style: AppText.rowTitle),
                      const SizedBox(height: 4),
                      Text(_steps[i].$2, style: AppText.body),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            PrimaryButton(
              label: 'Open CarVitals settings',
              large: true,
              onTap: openAppSettings,
            ),
          ],
        ),
      ),
    );
  }
}
