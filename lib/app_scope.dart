import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'data/database.dart';
import 'data/receipt_storage.dart';
import 'features/garage/garage_models.dart';
import 'features/garage/garage_repository.dart';
import 'notifications/reminder_notifier.dart';
import 'services/lookups.dart';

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
    required this.notifier,
    required this.lookups,
    required this.notificationTaps,
    required super.child,
  });

  final AppDatabase db;
  final GarageStore garage;
  final ReceiptStorage receipts;
  final ReminderNotifier notifier;

  /// VIN decode, fuel economy and recall lookups.
  final Lookups lookups;

  /// The payload of a tapped notification, for the shell to act on. Set back
  /// to null once handled.
  final ValueNotifier<String?> notificationTaps;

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
      lookups != oldWidget.lookups;
}
