import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/failures.dart';
import '../../core/theme.dart';
import '../../core/time_format.dart';
import '../../data/models/app_user.dart';
import '../../data/models/message.dart';
import '../../data/repositories/repositories.dart';
import '../../widgets/common.dart';
import '../home/presence_scope.dart';
import 'composer.dart';
import 'conversation_controller.dart';
import 'message_actions.dart';
import 'message_bubble.dart';

/// One open conversation with [otherUid].
class ConversationView extends StatelessWidget {
  const ConversationView({
    super.key,
    required this.otherUid,
    required this.showBack,
    this.onClose,
  });

  final String otherUid;
  final bool showBack;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => ConversationController(
        repository: context.read<ChatRepository>(),
        me: context.read<AppUser>().uid,
        otherUid: otherUid,
      )..start(),
      child: _ConversationScaffold(
        otherUid: otherUid,
        showBack: showBack,
        onClose: onClose,
      ),
    );
  }
}

class _ConversationScaffold extends StatefulWidget {
  const _ConversationScaffold({
    required this.otherUid,
    required this.showBack,
    this.onClose,
  });

  final String otherUid;
  final bool showBack;
  final VoidCallback? onClose;

  @override
  State<_ConversationScaffold> createState() => _ConversationScaffoldState();
}

class _ConversationScaffoldState extends State<_ConversationScaffold> {
  late final Stream<AppUser?> _other = context
      .read<ProfileRepository>()
      .watchUser(widget.otherUid);
  late final AppLifecycleListener _lifecycle;
  final _composer = GlobalKey<ComposerState>();

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => context.read<ConversationController>().onResumed(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUser?>(
      stream: _other,
      builder: (context, snapshot) {
        final other = snapshot.data;
        return Scaffold(
          appBar: _Header(
            other: other,
            showBack: widget.showBack,
            onClose: widget.onClose,
          ),
          body: Column(
            children: [
              const Divider(),
              Expanded(
                child: _MessageList(
                  other: other,
                  onReply: (m) {
                    context.read<ConversationController>().startReply(m);
                    _composer.currentState?.focus();
                  },
                  onEdit: (m) {
                    context.read<ConversationController>().startEdit(m);
                    _composer.currentState?.setText(m.text);
                  },
                  onSayHi: () => _composer.currentState?.sendText('👋'),
                ),
              ),
              Composer(key: _composer, otherName: other?.name ?? ''),
            ],
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget implements PreferredSizeWidget {
  const _Header({required this.other, required this.showBack, this.onClose});

  final AppUser? other;
  final bool showBack;
  final VoidCallback? onClose;

  @override
  Size get preferredSize => const Size.fromHeight(68);

  @override
  Widget build(BuildContext context) {
    final now = context.watch<NowTicker>().now;
    final controller = context.watch<ConversationController>();
    final theme = Theme.of(context);
    final palette = ChatPalette.of(context);
    final o = other;

    final typing = controller.chat?.isTyping(controller.otherUid, now) ?? false;
    final String status;
    Color statusColor = palette.muted;
    if (o == null) {
      status = '';
    } else if (typing) {
      status = 'typing…';
      statusColor = theme.colorScheme.primary;
    } else if (o.isOnline(now)) {
      status = 'online';
      statusColor = palette.online;
    } else {
      status = TimeFormat.lastSeen(o.lastSeen, now);
    }

    return AppBar(
      toolbarHeight: 68,
      automaticallyImplyLeading: false,
      titleSpacing: showBack ? 0 : 20,
      leading: showBack
          ? IconButton(
              tooltip: 'Back',
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => Navigator.of(context).maybePop(),
            )
          : null,
      title: Row(
        children: [
          Avatar(user: o, size: 40, showOnline: true),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  o?.name ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 160),
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [...previous, ?current],
                  ),
                  child: Text(
                    status,
                    key: ValueKey(status),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        if (o?.username != null)
          IconButton(
            tooltip: 'Copy ${o!.handle}',
            icon: const Icon(Icons.alternate_email_rounded),
            onPressed: () {
              unawaited(Clipboard.setData(ClipboardData(text: o.handle)));
              showMessage(context, 'Copied ${o.handle}');
            },
          ),
        if (onClose != null)
          IconButton(
            tooltip: 'Close',
            icon: const Icon(Icons.close_rounded),
            onPressed: onClose,
          ),
        const SizedBox(width: 8),
      ],
    );
  }
}

/// Entries shown in the (bottom-up) message list.
sealed class _Entry {
  const _Entry();
}

class _MessageEntry extends _Entry {
  const _MessageEntry(
    this.message, {
    required this.first,
    required this.last,
    required this.status,
  });

  final Message message;
  final bool first;
  final bool last;
  final String? status;
}

class _DayEntry extends _Entry {
  const _DayEntry(this.day);

  final DateTime day;
}

class _TypingEntry extends _Entry {
  const _TypingEntry();
}

class _LoaderEntry extends _Entry {
  const _LoaderEntry();
}

class _MessageList extends StatefulWidget {
  const _MessageList({
    required this.other,
    required this.onReply,
    required this.onEdit,
    required this.onSayHi,
  });

  final AppUser? other;
  final ValueChanged<Message> onReply;
  final ValueChanged<Message> onEdit;
  final VoidCallback onSayHi;

  @override
  State<_MessageList> createState() => _MessageListState();
}

class _MessageListState extends State<_MessageList> {
  final _scroll = ScrollController();
  bool _showJump = false;

  /// Consecutive messages from one person within this gap form a group.
  static const Duration groupGap = Duration(minutes: 5);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final p = _scroll.position;
    if (p.pixels > p.maxScrollExtent - 400) {
      context.read<ConversationController>().loadMore();
    }
    final show = p.pixels > 600;
    if (show != _showJump) setState(() => _showJump = show);
  }

  void _jumpToLatest() {
    if (!_scroll.hasClients) return;
    unawaited(
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  bool _together(Message a, Message b, DateTime now) =>
      a.senderId == b.senderId &&
      TimeFormat.sameDay(a.sentAtOr(now), b.sentAtOr(now)) &&
      a.sentAtOr(now).difference(b.sentAtOr(now)).abs() < groupGap;

  List<_Entry> _entries(ConversationController c, DateTime now) {
    final msgs = c.messages; // newest first
    final out = <_Entry>[];
    if (c.chat?.isTyping(c.otherUid, now) ?? false) {
      out.add(const _TypingEntry());
    }
    final lastOwn = msgs.indexWhere((m) => m.senderId == c.me);
    for (var i = 0; i < msgs.length; i++) {
      final m = msgs[i];
      final newer = i > 0 ? msgs[i - 1] : null;
      final older = i + 1 < msgs.length ? msgs[i + 1] : null;
      String? status;
      if (i == lastOwn) {
        status = m.pending
            ? 'Sending…'
            : (c.chat?.hasRead(c.otherUid, m.sentAt) ?? false)
            ? 'Seen'
            : 'Sent';
      }
      out.add(
        _MessageEntry(
          m,
          first: older == null || !_together(m, older, now),
          last: newer == null || !_together(newer, m, now),
          status: status,
        ),
      );
      final day = m.sentAtOr(now);
      final olderDay = older?.sentAtOr(now);
      if (olderDay == null ? !c.hasMore : !TimeFormat.sameDay(day, olderDay)) {
        out.add(_DayEntry(day));
      }
    }
    if (c.hasMore) out.add(const _LoaderEntry());
    return out;
  }

  Future<void> _openActions(Message m) async {
    final c = context.read<ConversationController>();
    final now = DateTime.now();
    final action = await showMessageActions(
      context,
      message: m,
      myReaction: m.reactions[c.me],
      canEdit: m.canEdit(c.me, now),
      canDelete: m.canDelete(c.me),
    );
    if (!mounted || action == null) return;
    try {
      switch (action) {
        case ReactAction(:final emoji):
          await c.react(m, emoji);
        case ReplyAction():
          widget.onReply(m);
        case CopyAction():
          await Clipboard.setData(ClipboardData(text: m.text));
          if (mounted) showMessage(context, 'Copied');
        case EditAction():
          widget.onEdit(m);
        case DeleteAction():
          await c.delete(m);
      }
    } catch (e) {
      if (mounted) showMessage(context, _describe(e));
    }
  }

  String _describe(Object e) => e is AppFailure
      ? e.message
      : 'That didn’t work. Check your connection and try again.';

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ConversationController>();
    final now = context.watch<NowTicker>().now;
    final theme = Theme.of(context);

    if (c.error != null && c.page == null) {
      return const EmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Can’t open this chat',
        body: 'Check your connection and try again.',
      );
    }
    if (c.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (c.messages.isEmpty && !(c.chat?.isTyping(c.otherUid, now) ?? false)) {
      final name = widget.other?.name ?? 'them';
      return EmptyState(
        title: 'Say hi to $name',
        body:
            'Messages appear here as soon as they’re sent. '
            'Only the two of you can read them.',
        action: OutlinedButton.icon(
          onPressed: widget.onSayHi,
          icon: const Text('👋', style: TextStyle(fontSize: 18)),
          label: const Text('Wave hello'),
        ),
      );
    }

    final entries = _entries(c, now);
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final otherName = widget.other?.name ?? '';

    return Stack(
      children: [
        Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView.builder(
              controller: _scroll,
              reverse: true,
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
              itemCount: entries.length,
              itemBuilder: (context, i) {
                final e = entries[i];
                switch (e) {
                  case _TypingEntry():
                    return const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: TypingBubble(),
                    );
                  case _LoaderEntry():
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(
                        child: SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.4),
                        ),
                      ),
                    );
                  case _DayEntry(:final day):
                    return DaySeparator(label: TimeFormat.dayLabel(day, now));
                  case _MessageEntry():
                    final m = e.message;
                    final mine = m.senderId == c.me;
                    final reply = m.replyTo;
                    return MessageBubble(
                      key: ValueKey(m.id),
                      message: m,
                      mine: mine,
                      firstInGroup: e.first,
                      lastInGroup: e.last,
                      status: e.status,
                      replyAuthor: reply == null
                          ? null
                          : reply.senderId == c.me
                          ? 'You'
                          : otherName,
                      animateIn: !reduceMotion && c.isFresh(m.id),
                      onReply: () => widget.onReply(m),
                      onOpenActions: () => _openActions(m),
                    );
                }
              },
            ),
          ),
        ),
        Positioned(
          right: 16,
          bottom: 12,
          child: AnimatedScale(
            scale: _showJump ? 1 : 0,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            child: FloatingActionButton.small(
              heroTag: null,
              tooltip: 'Jump to latest',
              backgroundColor: theme.colorScheme.surfaceContainerLowest,
              foregroundColor: theme.colorScheme.onSurface,
              onPressed: _jumpToLatest,
              child: const Icon(Icons.arrow_downward_rounded),
            ),
          ),
        ),
      ],
    );
  }
}
