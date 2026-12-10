import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../data/backup.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/app_buttons.dart';
import '../../ui/widgets/confirm_dialog.dart';

/// Settings → Backup: "Back up now" saves one file through Android's save
/// screen (pick Google Drive there), and "Restore from backup" reads one back.
class BackupSection extends StatefulWidget {
  const BackupSection({super.key});

  @override
  State<BackupSection> createState() => _BackupSectionState();
}

enum _Busy { none, backingUp, restoring }

class _BackupSectionState extends State<BackupSection> {
  DateTime? _last;
  bool _loaded = false;
  _Busy _busy = _Busy.none;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      _loadLast();
    }
  }

  Future<BackupService> _service() async {
    final scope = AppScope.of(context);
    final files = scope.backupFiles;
    return BackupService(db: scope.db, docs: await files.docs(), temp: await files.temp());
  }

  Future<void> _loadLast() async {
    // Straight from the database: no folders needed just to show the time.
    final v = await AppScope.of(context).db.setting(BackupService.lastBackupKey);
    final last = v == null ? null : DateTime.tryParse(v);
    if (mounted) setState(() => _last = last);
  }

  void _say(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _backUp() async {
    final files = AppScope.of(context).backupFiles;
    setState(() => _busy = _Busy.backingUp);
    try {
      final service = await _service();
      final now = DateTime.now();
      final zip = await service.create(now: now);
      try {
        final saved = await files.save(zip, BackupService.fileNameFor(now));
        if (saved) {
          await service.markBackedUp(now);
          if (mounted) setState(() => _last = now);
          _say('Backup saved.');
        }
      } finally {
        if (zip.existsSync()) await zip.delete();
      }
    } catch (e) {
      debugPrint('CarVitals: backup failed: $e');
      _say('The backup could not be made. Nothing was changed.');
    } finally {
      if (mounted) setState(() => _busy = _Busy.none);
    }
  }

  Future<void> _restore() async {
    final files = AppScope.of(context).backupFiles;
    setState(() => _busy = _Busy.restoring);
    StagedBackup? staged;
    try {
      final service = await _service();
      final picked = await files.pick(await files.temp());
      if (picked == null) return;
      try {
        staged = await service.stage(picked);
      } finally {
        if (picked.existsSync()) await picked.delete();
      }
      if (!mounted) return;
      final m = staged.manifest;
      final ok = await showDestructiveDialog(
        context,
        title: 'Replace everything with this backup?',
        body: 'Backup from ${formatBackupTime(m.createdAt)}: '
            '${_count(m.vehicles, 'car')}, ${_count(m.serviceRecords, 'service record')}, '
            '${_count(m.photos, 'photo')}.\n\n'
            'Every car, record, reminder and photo now on this phone is replaced. '
            'This cannot be undone. Back up first if you want to keep what is here.',
        confirmLabel: 'Restore',
        slide: true,
      );
      if (!ok) return;
      await service.restore(staged);
      staged = null;
      if (mounted) setState(() => _last = m.createdAt);
      _say('Restored ${_count(m.vehicles, 'car')} and ${_count(m.serviceRecords, 'service record')}.');
    } on BackupException catch (e) {
      _say(e.message);
    } catch (e) {
      debugPrint('CarVitals: restore failed: $e');
      _say('The restore did not work. Your data was not changed.');
    } finally {
      await staged?.discard();
      if (mounted) setState(() => _busy = _Busy.none);
    }
  }

  @override
  Widget build(BuildContext context) {
    final idle = _busy == _Busy.none;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border, width: AppSpace.borderWidth),
        borderRadius: BorderRadius.circular(AppSpace.listCardRadius),
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Backup file', style: AppText.rowTitle),
          const SizedBox(height: 2),
          Text(
            switch (_busy) {
              _Busy.backingUp => 'Making the backup',
              _Busy.restoring => 'Reading the backup',
              _Busy.none => _last == null
                  ? 'Never backed up. Save one to Google Drive so a lost phone '
                      'or a reinstall does not lose your cars and records.'
                  : 'Last backup ${formatBackupTime(_last!)}. Cars, records, '
                      'reminders, trips, settings and photos.',
            },
            style: AppText.caption,
          ),
          const SizedBox(height: 12),
          PrimaryButton(label: 'Back up now', onTap: idle ? _backUp : null),
          const SizedBox(height: 8),
          OutlineButton(label: 'Restore from backup', onTap: idle ? _restore : null),
        ],
      ),
    );
  }
}

/// "Dec 9, 2026 at 2:30 PM"
String formatBackupTime(DateTime t) =>
    DateFormat("MMM d, y 'at' h:mm a", 'en_US').format(t);

String _count(int n, String noun) => '$n $noun${n == 1 ? '' : 's'}';
