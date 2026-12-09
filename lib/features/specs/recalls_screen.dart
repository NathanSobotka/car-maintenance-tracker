import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../data/database.dart';
import '../../services/nhtsa_service.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/app_buttons.dart';
import '../../ui/widgets/press_feedback.dart';
import '../garage/formatters.dart';
import '../garage/garage_models.dart';
import 'spec_actions.dart';

/// Recalls for one car. NHTSA lists them by make, model and year, so a recall
/// here means that kind of car has one. NHTSA's VIN page answers for this exact
/// car, so there is a link to it.
class RecallsScreen extends StatefulWidget {
  const RecallsScreen({super.key, required this.vehicleId});

  final int vehicleId;

  static Route<void> route(int vehicleId) => MaterialPageRoute<void>(
        builder: (_) => RecallsScreen(vehicleId: vehicleId),
      );

  @override
  State<RecallsScreen> createState() => _RecallsScreenState();
}

class _RecallsScreenState extends State<RecallsScreen> {
  bool _checking = false;
  bool _markedSeen = false;

  Future<void> _check(VehicleSummary v) async {
    if (_checking) return;
    final scope = AppScope.of(context);
    setState(() => _checking = true);
    final message = await checkRecallsNow(scope, v);
    if (!mounted) return;
    setState(() => _checking = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ColoredBox(
      color: AppColors.background,
      child: ListenableBuilder(
        listenable: scope.garage,
        builder: (context, _) {
          final v = scope.garage.data?.vehicleById(widget.vehicleId);
          if (v == null) return const SizedBox.shrink();
          // Opening the list counts as seeing what was new.
          if (!_markedSeen && v.recalls.any((r) => r.status == 'new')) {
            _markedSeen = true;
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => scope.db.markRecallsSeen(v.id),
            );
          }
          final open = v.openRecalls;
          final closed = [
            for (final r in v.recalls)
              if (r.status == 'fixed' || r.status == 'dismissed') r,
          ];
          final vin = v.row.vin?.trim() ?? '';
          final checked = v.recallsCheckedAt;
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
                              constraints: const BoxConstraints(minHeight: AppSpace.minTap),
                              alignment: Alignment.centerLeft,
                              child: Text('Back to ${v.shortName}', style: AppText.link),
                            ),
                          ),
                          Semantics(
                            header: true,
                            child: Text('Recalls', style: AppText.detailTitle),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'These are recalls NHTSA lists for a ${v.row.year} ${v.name == v.shortName ? '' : '${v.shortName} '}'
                            'model. A repair may already be done on your car. Mark it Fixed '
                            'when it is, or check your VIN with NHTSA.',
                            style: AppText.body,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            checked == null
                                ? 'Not checked yet.'
                                : 'Last checked ${formatDate(checked)}.',
                            key: const ValueKey('recalls-checked'),
                            style: AppText.caption,
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              SoftButton(
                                label: _checking ? 'Checking\u2026' : 'Check now',
                                onTap: _checking ? null : () => _check(v),
                              ),
                              if (NhtsaService.looksLikeVin(vin))
                                SoftButton(
                                  label: 'Check my VIN on NHTSA',
                                  onTap: () => scope.lookups.openUrl(NhtsaService.vinRecallPage(vin)),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          if (v.recalls.isEmpty)
                            Text(
                              checked == null
                                  ? 'Tap Check now to look.'
                                  : 'No recalls found for this model.',
                              style: AppText.body,
                            )
                          else if (open.isEmpty)
                            Text('No open recalls.', style: AppText.body),
                        ],
                      ),
                    ),
                    SliverList.separated(
                      itemCount: open.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) => _RecallCard(recall: open[i]),
                    ),
                    if (closed.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 24, bottom: 10),
                          child: Text('Fixed or dismissed', style: AppText.sectionTitle),
                        ),
                      ),
                      SliverList.separated(
                        itemCount: closed.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, i) => _RecallCard(recall: closed[i]),
                      ),
                    ],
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

String _title(String component) {
  final lower = component.toLowerCase().trim();
  if (lower.isEmpty) return 'Recall';
  return lower[0].toUpperCase() + lower.substring(1);
}

class _RecallCard extends StatelessWidget {
  const _RecallCard({required this.recall});

  final Recall recall;

  @override
  Widget build(BuildContext context) {
    final db = AppScope.of(context).db;
    final r = recall;
    final closed = r.status == 'fixed' || r.status == 'dismissed';
    final date = r.reportDate;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border, width: AppSpace.borderWidth),
        borderRadius: BorderRadius.circular(AppSpace.listCardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(_title(r.component), style: AppText.rowTitle)),
              if (r.status == 'new')
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.dangerBg,
                    borderRadius: BorderRadius.circular(AppSpace.chipRadius),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 10),
                    child: Text('New', style: AppText.chip(AppColors.dangerText)),
                  ),
                ),
              if (closed)
                Text(r.status == 'fixed' ? 'Fixed' : 'Dismissed', style: AppText.caption),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            [
              r.campaignNumber,
              if (date != null) formatDate(date),
            ].join('  \u00b7  '),
            style: AppText.captionSmall,
          ),
          if (r.parkIt) ...[
            const SizedBox(height: 8),
            Text(
              'The maker says do not drive this car until it is fixed.',
              style: AppText.rowTitle.copyWith(color: AppColors.dangerText),
            ),
          ],
          if (r.summary.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(r.summary, style: AppText.body),
          ],
          if (r.consequence.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('What can happen', style: AppText.caption),
            Text(r.consequence, style: AppText.body),
          ],
          if (r.remedy.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('The fix', style: AppText.caption),
            Text(r.remedy, style: AppText.body),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: closed
                ? [
                    OutlineButton(
                      label: 'Reopen',
                      onTap: () => db.setRecallStatus(r.id, 'seen'),
                    ),
                  ]
                : [
                    SoftButton(
                      label: 'Mark fixed',
                      onTap: () => db.setRecallStatus(r.id, 'fixed'),
                    ),
                    OutlineButton(
                      label: 'Dismiss',
                      onTap: () => db.setRecallStatus(r.id, 'dismissed'),
                    ),
                  ],
          ),
        ],
      ),
    );
  }
}
