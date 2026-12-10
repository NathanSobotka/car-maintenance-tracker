import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'data/database.dart';
import 'data/receipt_storage.dart';
import 'features/garage/garage_models.dart';
import 'features/garage/garage_repository.dart';
import 'notifications/reminder_notifier.dart';
import 'services/backup_files.dart';
import 'services/car_photo.dart';
import 'services/export_share.dart';
import 'services/glovebox_lock.dart';
import 'services/lookups.dart';
import 'services/tracking.dart';
import 'widgets_home/home_widgets.dart';

/// Holds the latest garage data so every screen reads one shared copy instead
/// of each opening its own database query.
class GarageStore extends ChangeNotifier {
  GarageStore(this.repository) {
    _subscription = repository.watch().listen((data) {
      _data = data;
      notifyListeners();
    });
  }

  final GarageRepository repository;
  late final StreamSubscription<GarageData> _subscription;
  GarageData? _data;

  /// Null until the first read finishes.
  GarageData? get data => _data;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

/// Gives screens the database and the garage store.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.db,
    required this.garage,
    required this.receipts,
    required this.carPhotos,
    required this.notifier,
    required this.lookups,
    required this.tracking,
    required this.trackingPermissions,
    required this.activeTrip,
    required this.notificationTaps,
    required this.homeWidgets,
    required this.homeWidgetBridge,
    this.backupFiles = const DeviceBackupFiles(),
    required this.gloveboxStorage,
    this.gloveboxLock = const DeviceGloveboxLock(),
    this.exportShare = const DeviceExportShare(),
    required super.child,
  });

  final AppDatabase db;
  final GarageStore garage;
  final ReceiptStorage receipts;
  final CarPhotoService carPhotos;
  final ReminderNotifier notifier;

  /// VIN decode, fuel economy and recall lookups.
  final Lookups lookups;

  /// The Kotlin trip tracking side, and the permissions it needs.
  final TrackingBridge tracking;
  final TrackingPermissions trackingPermissions;

  /// The drive being measured now, or null. Refreshed when the app opens and
  /// when the tracking side says something changed.
  final ValueNotifier<ActiveTrip?> activeTrip;

  /// The payload of a tapped notification, for the shell to act on. Set back
  /// to null once handled.
  final ValueNotifier<String?> notificationTaps;

  /// The home screen widgets: what is placed, their settings, and drawing.
  final HomeWidgetService homeWidgets;

  /// Photos of the papers kept in the Glovebox, and the lock on it.
  final ReceiptStorage gloveboxStorage;
  final GloveboxLock gloveboxLock;

  /// The share sheet, for CSV and PDF exports.
  final ExportShare exportShare;

  /// Android's save and open screens for backup files.
  final BackupFiles backupFiles;
  final HomeWidgetBridge homeWidgetBridge;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope above this widget');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      db != oldWidget.db ||
      garage != oldWidget.garage ||
      receipts != oldWidget.receipts ||
      notifier != oldWidget.notifier ||
      lookups != oldWidget.lookups ||
      tracking != oldWidget.tracking;
}
