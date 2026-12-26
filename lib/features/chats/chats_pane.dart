import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/time_format.dart';
import '../../data/models/app_user.dart';
import '../../data/models/chat.dart';
import '../../data/repositories/repositories.dart';
import '../../widgets/common.dart';
import '../home/presence_scope.dart';

/// The list of conversations, newest activity first.
class ChatsPane extends StatefulWidget {
  const ChatsPane({
    super.key,
    required this.onOpen,
    required this.onNewChat,
    required this.onSettings,
    this.selectedUid,
  });

  final ValueChanged<String> onOpen;
  final VoidCallback onNewChat;
  final VoidCallback onSettings;
  final String? selectedUid;

  @override
  State<ChatsPane> createState() => _ChatsPaneState();
}

class _ChatsPaneState extends State<ChatsPane> {
  late final String _me = context.read<AppUser>().uid;
  late final Stream<List<Chat>> _chats = context
      .read<ChatRepository>()
      .watchChats(_me);

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AppUser>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
          child: Row(
            children: [
              const Wordmark(size: 28),
              const Spacer(),
              IconButton(
                tooltip: 'New chat',
                onPressed: widget.onNewChat,
                icon: const Icon(Icons.edit_square),
              ),
              const SizedBox(width: 4),
              Tooltip(
                message: 'Settings',
                child: InkResponse(
                  onTap: widget.onSettings,
                  radius: 24,
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Avatar(user: me, size: 34),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<Chat>>(
            stream: _chats,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const EmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Can’t load your chats',
                  body:
                      'Check your connection. They’ll appear as soon as '
                      'Natter can reach the server.',
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final chats = snapshot.data!
                  .where(
                    (c) =>
                        c.lastMessage != null ||
                        c.otherId(_me) == widget.selectedUid,
                  )
                  .toList();
              if (chats.isEmpty) {
                return EmptyState(
                  title: 'Nobody to natter with yet',
                  body:
                      'Find a friend by their username and say hello. '
                      'Yours is ${me.handle}.',
                  action: FilledButton.icon(
                    onPressed: widget.onNewChat,
                    icon: const Icon(Icons.person_search_rounded),
                    label: const Text('Find someone'),
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 24),
                itemCount: chats.length,
                itemBuilder: (context, i) {
                  final chat = chats[i];
                  final other = chat.otherId(_me);
                  return ChatTile(
                    key: ValueKey(chat.id),
                    chat: chat,
                    me: _me,
                    otherUid: other,
                    selected: other == widget.selectedUid,
                    onTap: () => widget.onOpen(other),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class ChatTile extends StatefulWidget {
  const ChatTile({
    super.key,
    required this.chat,
    required this.me,
    required this.otherUid,
    required this.onTap,
    this.selected = false,
  });

  final Chat chat;
  final String me;
  final String otherUid;
  final VoidCallback onTap;
  final bool selected;

  @override
  State<ChatTile> createState() => _ChatTileState();
}

class _ChatTileState extends State<ChatTile> {
  late final Stream<AppUser?> _other = context
      .read<ProfileRepository>()
      .watchUser(widget.otherUid);

  @override
  Widget build(BuildContext context) {
    final now = context.watch<NowTicker>().now;
    final theme = Theme.of(context);
    final palette = ChatPalette.of(context);
    final chat = widget.chat;
    final unread = chat.unreadFor(widget.me);
    final last = chat.lastMessage;
    final typing = chat.isTyping(widget.otherUid, now);

    return StreamBuilder<AppUser?>(
      stream: _other,
      builder: (context, snapshot) {
        final other = snapshot.data;
        final name = other?.name ?? ' ';

        final String preview;
        if (typing) {
          preview = 'typing…';
        } else if (last == null) {
          preview = 'No messages yet';
        } else if (last.text.isEmpty) {
          preview = 'Message deleted';
        } else {
          preview = last.senderId == widget.me
              ? 'You: ${last.text}'
              : last.text;
        }

        return Semantics(
          button: true,
          selected: widget.selected,
          label: '$name. $preview${unread > 0 ? '. $unread unread' : ''}',
          excludeSemantics: true,
          child: Material(
            color: widget.selected
                ? theme.colorScheme.primaryContainer
                : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: widget.onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Avatar(user: other, size: 50, showOnline: true),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: unread > 0
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            preview,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: typing
                                  ? theme.colorScheme.primary
                                  : unread > 0
                                  ? theme.colorScheme.onSurface
                                  : palette.muted,
                              fontWeight: typing || unread > 0
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              fontStyle: last != null && last.text.isEmpty
                                  ? FontStyle.italic
                                  : FontStyle.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          last?.sentAt == null
                              ? ''
                              : TimeFormat.listTime(last!.sentAt!, now),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: unread > 0
                                ? theme.colorScheme.primary
                                : palette.muted,
                            fontWeight: unread > 0
                                ? FontWeight.w600
                                : FontWeight.w400,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 6),
                        _UnreadBadge(count: unread),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _UnreadBadge extends StatelessWidget {
  const _UnreadBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedScale(
      scale: count > 0 ? 1 : 0,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutBack,
      child: Container(
        constraints: const BoxConstraints(minWidth: 22),
        height: 22,
        padding: const EdgeInsets.symmetric(horizontal: 7),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: scheme.primary,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text(
          count > 99 ? '99+' : '$count',
          style: TextStyle(
            color: scheme.onPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            height: 1,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}
