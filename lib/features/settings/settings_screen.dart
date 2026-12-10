import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../app_scope.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/app_buttons.dart';
import '../../ui/widgets/press_feedback.dart';
import '../../ui/widgets/section_title.dart';
import '../export/export_actions.dart';
import '../garage/garage_repository.dart';
import '../tracking/tracking_setup_screen.dart';
import '../widgets/widgets_screen.dart';
import 'backup_section.dart';
import 'battery_help_screen.dart';

/// Settings: appearance, notifications, the monthly mileage nudge and the
/// battery setup, mileage tracking, widgets, and backup and restore.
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
        final data = scope.garage.data;
        final nudge = data?.nudgeEnabled ?? true;
        final theme = scope.garage.data?.themeMode ?? ThemeMode.system;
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
            const SectionTitle('Appearance'),
            _Card(
              children: [
                for (final (i, option) in _themeOptions.indexed)
                  _ChoiceRow(
                    label: option.$2,
                    detail: option.$3,
                    selected: theme == option.$1,
                    showDivider: i > 0,
                    onTap: () => scope.db.setSetting(
                      SettingKeys.themeMode,
                      option.$1.name,
                    ),
                  ),
              ],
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
            if ((data?.vehicles ?? const []).isNotEmpty) ...[
              const SectionTitle('Mileage tracking'),
              _Card(
                children: [
                  for (final v in data!.vehicles)
                    PressFeedback(
                      onTap: () => Navigator.of(context, rootNavigator: true)
                          .push(TrackingSetupScreen.route(v.id)),
                      child: _Row(
                        title: v.name,
                        subtitle: v.row.trackingMode == 'bluetooth'
                            ? 'Bluetooth, ${v.row.bluetoothName ?? 'no device picked'}'
                            : 'Manual, you type the mileage',
                        trailing: Icon(Icons.chevron_right, color: AppColors.textMuted),
                      ),
                    ),
                ],
              ),
            ],
            const SectionTitle('Home screen widgets'),
            _Card(
              children: [
                PressFeedback(
                  onTap: () => Navigator.of(context, rootNavigator: true)
                      .push(WidgetsScreen.route()),
                  child: _Row(
                    title: 'Your widgets',
                    subtitle: 'Add, design and change home screen widgets',
                    trailing: Icon(Icons.chevron_right, color: AppColors.textMuted),
                  ),
                ),
              ],
            ),
            const SectionTitle('Backup'),
            const BackupSection(),
            const SectionTitle('Export'),
            _Card(
              children: [
                PressFeedback(
                  onTap: () => chooseAndExport(context, ExportFormat.pdf),
                  child: _Row(
                    title: 'Service history PDF',
                    subtitle: 'To print, email or hand to a buyer.',
                    trailing: Icon(Icons.chevron_right, color: AppColors.textMuted),
                  ),
                ),
                PressFeedback(
                  onTap: () => chooseAndExport(context, ExportFormat.csv),
                  child: _Row(
                    title: 'Spreadsheet (CSV)',
                    subtitle: 'Opens in Google Sheets or Excel.',
                    trailing: Icon(Icons.chevron_right, color: AppColors.textMuted),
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
                  child: _Row(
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

/// The three theme choices. Follow phone is the default.
const List<(ThemeMode, String, String)> _themeOptions = [
  (ThemeMode.system, 'Follow phone', 'Light or dark, as the phone is set.'),
  (ThemeMode.light, 'Light', 'Always light.'),
  (ThemeMode.dark, 'Dark', 'Always dark.'),
];

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({
    required this.label,
    required this.detail,
    required this.selected,
    required this.showDivider,
    required this.onTap,
  });

  final String label;
  final String detail;
  final bool selected;
  final bool showDivider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: PressFeedback(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSpace.minTap),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            border: showDivider
                ? Border(
                    top: BorderSide(
                      color: AppColors.border,
                      width: AppSpace.borderWidth,
                    ),
                  )
                : null,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AppText.rowTitle),
                    const SizedBox(height: 2),
                    Text(detail, style: AppText.caption),
                  ],
                ),
              ),
              if (selected)
                Icon(Icons.check, size: 22, color: AppColors.primaryText),
            ],
          ),
        ),
      ),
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
