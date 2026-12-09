import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/app_buttons.dart';
import '../../ui/widgets/press_feedback.dart';
import 'formatters.dart';
import 'garage_models.dart';
import 'vehicle_detail_screen.dart';

/// Cars you no longer own, with a Restore action. History is kept for each.
class SoldCarsScreen extends StatelessWidget {
  const SoldCarsScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute<void>(builder: (_) => const SoldCarsScreen());

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ColoredBox(
      color: AppColors.background,
      child: ListenableBuilder(
        listenable: scope.garage,
        builder: (context, _) {
          final sold = scope.garage.data?.sold ?? const <VehicleSummary>[];
          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.screenSide,
                  AppSpace.detailTop,
                  AppSpace.screenSide,
                  24,
                ),
                sliver: SliverMainAxisGroup(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          PressFeedback(
                            onTap: () => Navigator.of(context).maybePop(),
                            child: Container(
                              constraints: const BoxConstraints(
                                minHeight: AppSpace.minTap,
                              ),
                              alignment: Alignment.centerLeft,
                              child: Text('Back to garage', style: AppText.link),
                            ),
                          ),
                          Semantics(
                            header: true,
                            child: Text('Sold cars', style: AppText.detailTitle),
                          ),
                          const SizedBox(height: 14),
                          if (sold.isEmpty)
                            Text('No sold cars.', style: AppText.body),
                        ],
                      ),
                    ),
                    SliverList.separated(
                      itemCount: sold.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) => _SoldCard(
                        vehicle: sold[i],
                        onOpen: () => Navigator.of(context)
                            .push(VehicleDetailScreen.route(sold[i].id)),
                        onRestore: () =>
                            scope.db.restoreVehicle(sold[i].id),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SoldCard extends StatelessWidget {
  const _SoldCard({
    required this.vehicle,
    required this.onOpen,
    required this.onRestore,
  });

  final VehicleSummary vehicle;
  final VoidCallback onOpen;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final soldDate = vehicle.row.soldDate!;
    return PressFeedback(
      onTap: onOpen,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(
            color: AppColors.border,
            width: AppSpace.borderWidth,
          ),
          borderRadius: BorderRadius.circular(AppSpace.listCardRadius),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(vehicle.name, style: AppText.cardTitleSmall),
                  const SizedBox(height: 2),
                  Text('Sold ${formatDate(soldDate)}', style: AppText.body),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SoftButton(label: 'Restore', onTap: onRestore),
          ],
        ),
      ),
    );
  }
}
