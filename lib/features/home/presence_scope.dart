import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../data/models/app_user.dart';
import '../../data/repositories/repositories.dart';

/// Ticks every few seconds so "online", "typing…" and relative times expire
/// on screen without waiting for the next database change.
class NowTicker extends ChangeNotifier {
  NowTicker({Duration every = const Duration(seconds: 10)}) {
    _timer = Timer.periodic(every, (_) => notifyListeners());
  }

  late final Timer _timer;

  DateTime get now => DateTime.now();

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }
}

/// Marks the signed-in person online while the app is visible, with a
/// heartbeat, and offline when it is hidden or closed.
class PresenceScope extends StatefulWidget {
  const PresenceScope({super.key, required this.child});

  final Widget child;

  static const Duration heartbeat = Duration(seconds: 60);

  @override
  State<PresenceScope> createState() => _PresenceScopeState();
}

class _PresenceScopeState extends State<PresenceScope> {
  late final ProfileRepository _profiles = context.read<ProfileRepository>();
  late final String _uid = context.read<AppUser>().uid;
  late final AppLifecycleListener _lifecycle;
  final NowTicker _ticker = NowTicker();
  Timer? _beat;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onShow: _online,
      onResume: _online,
      onHide: _offline,
      onDetach: _offline,
    );
    _online();
  }

  void _online() {
    _write(true);
    _beat?.cancel();
    _beat = Timer.periodic(PresenceScope.heartbeat, (_) => _write(true));
  }

  void _offline() {
    _beat?.cancel();
    _beat = null;
    _write(false);
  }

  void _write(bool online) {
    unawaited(
      _profiles.setPresence(_uid, online: online).catchError((Object _) {}),
    );
  }

  @override
  void dispose() {
    _beat?.cancel();
    _lifecycle.dispose();
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<NowTicker>.value(
      value: _ticker,
      child: widget.child,
    );
  }
}
