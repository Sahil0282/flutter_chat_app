import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../widgets/common.dart';
import '../chats/chats_pane.dart';
import '../conversation/conversation_view.dart';
import '../search/new_chat_page.dart';
import '../settings/settings_page.dart';

/// The signed-in app. It owns a nested navigator so that every screen it
/// opens still sees the signed-in user and the repositories above it.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  /// Width at which the chats list and the conversation sit side by side.
  static const double twoPaneWidth = 840;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final _navigator = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return NavigatorPopHandler<Object?>(
      onPopWithResult: (_) => unawaited(_navigator.currentState?.maybePop()),
      child: Navigator(
        key: _navigator,
        onGenerateRoute: (_) =>
            MaterialPageRoute<void>(builder: (_) => const _HomeLayout()),
      ),
    );
  }
}

class _HomeLayout extends StatefulWidget {
  const _HomeLayout();

  @override
  State<_HomeLayout> createState() => _HomeLayoutState();
}

class _HomeLayoutState extends State<_HomeLayout> {
  /// The other person in the open conversation (two-pane layout only).
  String? _openUid;

  bool _isWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= HomeShell.twoPaneWidth;

  void _open(String otherUid) {
    if (_isWide(context)) {
      setState(() => _openUid = otherUid);
      return;
    }
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ConversationView(otherUid: otherUid, showBack: true),
        ),
      ),
    );
  }

  Future<void> _newChat() async {
    final picked = _isWide(context)
        ? await showDialog<String>(
            context: context,
            useRootNavigator: false,
            builder: (_) => const Dialog(
              clipBehavior: Clip.antiAlias,
              child: SizedBox(width: 460, height: 560, child: NewChatPage()),
            ),
          )
        : await Navigator.of(context).push<String>(
            MaterialPageRoute(builder: (_) => const NewChatPage()),
          );
    if (picked != null && mounted) _open(picked);
  }

  void _settings() {
    unawaited(
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const SettingsPage())),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chats = ChatsPane(
      selectedUid: _isWide(context) ? _openUid : null,
      onOpen: _open,
      onNewChat: _newChat,
      onSettings: _settings,
    );
    if (!_isWide(context)) return Scaffold(body: SafeArea(child: chats));

    final open = _openUid;
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            SizedBox(width: 360, child: chats),
            const VerticalDivider(width: 1),
            Expanded(
              child: open == null
                  ? const _NothingOpen()
                  : ConversationView(
                      key: ValueKey(open),
                      otherUid: open,
                      showBack: false,
                      onClose: () => setState(() => _openUid = null),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NothingOpen extends StatelessWidget {
  const _NothingOpen();

  @override
  Widget build(BuildContext context) {
    return const EmptyState(
      title: 'Pick a conversation',
      body: 'Choose someone on the left, or start a new chat with the pencil.',
    );
  }
}
