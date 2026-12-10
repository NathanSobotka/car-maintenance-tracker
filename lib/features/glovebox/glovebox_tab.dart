import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../services/glovebox_lock.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/app_buttons.dart';
import 'glovebox_screen.dart';

/// Runs something that leaves the app (the camera or gallery) without the
/// Glovebox locking behind it.
typedef External = Future<T> Function<T>(Future<T> Function() action);

/// The Glovebox tab. It stays locked until the phone's screen lock is passed,
/// and locks again when you leave the tab or the app. While locked nothing
/// inside is built, so no paper can be on screen.
class GloveboxTab extends StatefulWidget {
  const GloveboxTab({super.key, required this.active});

  /// Whether this tab is the one showing.
  final bool active;

  @override
  State<GloveboxTab> createState() => _GloveboxTabState();
}

class _GloveboxTabState extends State<GloveboxTab> with WidgetsBindingObserver {
  GloveboxLock? _lock;
  bool _unlocked = false;
  bool _asking = false;
  bool _external = false;
  String? _problem;
  final GlobalKey<NavigatorState> _navigator = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _lock = AppScope.of(context).gloveboxLock;
  }

  @override
  void didUpdateWidget(GloveboxTab old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _unlock();
    if (!widget.active && old.active) _lockNow();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The unlock prompt and the camera put the app in the background too.
    if (state == AppLifecycleState.paused && !_asking && !_external) {
      _lockNow();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_unlocked) _lock?.setSecure(false);
    super.dispose();
  }

  void _lockNow() {
    if (!_unlocked) return;
    _lock!.setSecure(false);
    setState(() => _unlocked = false);
  }

  Future<void> _unlock() async {
    if (_asking || _unlocked) return;
    _asking = true;
    try {
      final lock = _lock!;
      if (!await lock.available()) {
        if (mounted) {
          setState(
            () => _problem =
                'Set a screen lock (PIN, pattern, password '
                'or fingerprint) in the phone\'s settings to use the Glovebox.',
          );
        }
        return;
      }
      final ok = await lock.unlock();
      if (!mounted || !ok || !widget.active) return;
      await lock.setSecure(true);
      if (mounted) {
        setState(() {
          _unlocked = true;
          _problem = null;
        });
      }
    } finally {
      _asking = false;
    }
  }

  Future<T> _runExternal<T>(Future<T> Function() action) async {
    _external = true;
    try {
      return await action();
    } finally {
      _external = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_unlocked) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.screenSide,
          AppSpace.homeTop,
          AppSpace.screenSide,
          24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text('Glovebox', style: AppText.screenTitle),
            ),
            const Spacer(),
            Icon(Icons.lock_outline, size: 48, color: AppColors.textMuted),
            const SizedBox(height: 12),
            Text(
              _problem ?? 'Locked. Use your phone\'s PIN or fingerprint.',
              textAlign: TextAlign.center,
              style: AppText.body,
            ),
            const SizedBox(height: 20),
            PrimaryButton(label: 'Unlock', onTap: _unlock),
            const Spacer(),
          ],
        ),
      );
    }
    return NavigatorPopHandler(
      enabled: widget.active,
      onPopWithResult: (_) => _navigator.currentState?.maybePop(),
      child: Navigator(
        key: _navigator,
        onGenerateRoute: (_) => MaterialPageRoute<void>(
          builder: (_) => GloveboxScreen(external: _runExternal),
        ),
      ),
    );
  }
}
