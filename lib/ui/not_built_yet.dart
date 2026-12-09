import 'package:material_ui/material_ui.dart';

/// Stand-in for buttons whose screens come in a later phase of PLAN.md, so a
/// tap never looks broken. Delete each call as its screen is built.
void showNotBuiltYet(BuildContext context, String what) {
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('$what is not built yet.')));
}
