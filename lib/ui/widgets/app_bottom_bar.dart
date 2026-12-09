import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'press_feedback.dart';

/// Four text tabs: Garage, Reminders, History, Settings.
///
/// The mockup draws the bar as 72 of content plus a 1px top border (73 in
/// total, measured from docs/mockups/a_home.png). The phone's own gesture bar
/// area is added below it.
class AppBottomBar extends StatelessWidget {
  const AppBottomBar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  static const List<String> labels = [
    'Garage',
    'Reminders',
    'History',
    'Settings',
  ];

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(
            color: AppColors.border,
            width: AppSpace.borderWidth,
          ),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SizedBox(
          height: AppSpace.bottomBarHeight,
          child: Row(
            children: [
              for (var i = 0; i < labels.length; i++)
                Expanded(
                  child: PressFeedback(
                    onTap: () => onSelected(i),
                    child: Semantics(
                      selected: i == selectedIndex,
                      child: Center(
                        child: Text(
                          labels[i],
                          style: i == selectedIndex
                              ? AppText.tabLabelActive
                              : AppText.tabLabel,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
