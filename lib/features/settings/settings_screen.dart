import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../app_scope.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/app_buttons.dart';
import '../../ui/widgets/press_feedback.dart';
import '../../ui/widgets/section_title.dart';
import '../garage/garage_repository.dart';
import 'battery_help_screen.dart';

/// Settings: notifications, the monthly mileage nudge and the battery setup.
/// Units, export and Bluetooth tracking come in later phases.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with WidgetsBindingObserver {
  bool? _enabled;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Back from the system settings: the user may have switched them on.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final enabled = await AppScope.of(context).notifier.areEnabled();
    if (mounted) setState(() => _enabled = enabled);
  }

  Future<void> _turnOn() async {
    final granted = await AppScope.of(context).notifier.requestPermission();
    // After two refusals Android stops asking, so send the user to the app's
    // system settings instead.
    if (!granted) await openAppSettings();
    await _refresh();
  }

  void _sendTest() {
    AppScope.of(context).notifier.scheduleTest(const Duration(minutes: 1));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Test scheduled for about a minute from now. Lock the phone to '
            'check it arrives with the screen off. Android may hold it a few '
            'minutes.',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ListenableBuilder(
      listenable: scope.garage,
      builder: (context, _) {
        final nudge = scope.garage.data?.nudgeEnabled ?? true;
        return ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screenSide,
            AppSpace.homeTop,
            AppSpace.screenSide,
            24,
          ),
          children: [
            Semantics(
              header: true,
              child: Text('Settings', style: AppText.screenTitle),
            ),
            const SectionTitle('Notifications'),
            _Card(
              children: [
                _Row(
                  title: 'Reminders',
                  subtitle: switch (_enabled) {
                    null => 'Checking',
                    true => 'On. You get a heads up before a service is due.',
                    false => 'Off. Reminders only show inside the app.',
                  },
                ),
                if (_enabled == false)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    child: PrimaryButton(
                      label: 'Turn on notifications',
                      onTap: _turnOn,
                    ),
                  ),
                if (_enabled == true)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    child: OutlineButton(
                      label: 'Send a test notification',
                      onTap: _sendTest,
                    ),
                  ),
              ],
            ),
            const SectionTitle('Mileage'),
            _Card(
              children: [
                _Row(
                  title: 'Monthly mileage reminder',
                  subtitle: 'Asks "Update your mileage?" 30 days after your '
                      'last update, so estimated dates stay right.',
                  trailing: Switch(
                    value: nudge,
                    activeThumbColor: AppColors.onPrimary,
                    activeTrackColor: AppColors.primary,
                    onChanged: (v) => scope.db.setSetting(
                      SettingKeys.nudgeEnabled,
                      v ? 'true' : 'false',
                    ),
                  ),
                ),
              ],
            ),
            const SectionTitle('Battery'),
            _Card(
              children: [
                PressFeedback(
                  onTap: () => Navigator.of(context, rootNavigator: true)
                      .push(BatteryHelpScreen.route()),
                  child: const _Row(
                    title: 'Samsung battery setup',
                    subtitle: 'Stop the phone from holding back reminders.',
                    trailing: Icon(
                      Icons.chevron_right,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(
            color: AppColors.border,
            width: AppSpace.borderWidth,
          ),
          borderRadius: BorderRadius.circular(AppSpace.listCardRadius),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      );
}

class _Row extends StatelessWidget {
  const _Row({required this.title, required this.subtitle, this.trailing});

  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.rowTitle),
                  const SizedBox(height: 2),
                  Text(subtitle, style: AppText.caption),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
          ],
        ),
      );
}
