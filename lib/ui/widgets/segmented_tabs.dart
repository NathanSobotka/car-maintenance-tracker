import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'press_feedback.dart';

/// Equal width tabs with a 3px blue underline on the active one, over a 1px
/// outline line.
class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: AppColors.outline,
            width: AppSpace.borderWidth,
          ),
        ),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: PressFeedback(
                onTap: () => onChanged(i),
                child: Semantics(
                  selected: i == selectedIndex,
                  child: Container(
                    constraints:
                        const BoxConstraints(minHeight: AppSpace.minTap),
                    alignment: Alignment.center,
                    decoration: i == selectedIndex
                        ? const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: AppColors.primary,
                                width: 3,
                              ),
                            ),
                          )
                        : null,
                    child: Text(
                      labels[i],
                      style: i == selectedIndex
                          ? AppText.segmentedTabActive
                          : AppText.segmentedTab,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
