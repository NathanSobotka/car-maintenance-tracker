import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// The 18px bold heading above a list. Default spacing is 24 above and 10 below.
class SectionTitle extends StatelessWidget {
  const SectionTitle(
    this.text, {
    super.key,
    this.padding = const EdgeInsets.only(top: 24, bottom: 10),
  });

  final String text;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Semantics(
        header: true,
        child: Text(text, style: AppText.sectionTitle),
      ),
    );
  }
}
