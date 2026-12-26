import 'package:material_ui/material_ui.dart';

import '../../data/models/message.dart';

/// What the person picked in the message menu.
sealed class MessageAction {
  const MessageAction();
}

class ReactAction extends MessageAction {
  const ReactAction(this.emoji);

  final String emoji;
}

class ReplyAction extends MessageAction {
  const ReplyAction();
}

class CopyAction extends MessageAction {
  const CopyAction();
}

class EditAction extends MessageAction {
  const EditAction();
}

class DeleteAction extends MessageAction {
  const DeleteAction();
}

/// Reactions on top, actions below. Deleting asks once more, because it
/// removes the text for both people and cannot be undone.
Future<MessageAction?> showMessageActions(
  BuildContext context, {
  required Message message,
  required String? myReaction,
  required bool canEdit,
  required bool canDelete,
}) async {
  if (message.deleted) return null;
  final picked = await showModalBottomSheet<MessageAction>(
    context: context,
    constraints: const BoxConstraints(maxWidth: 520),
    builder: (context) {
      final theme = Theme.of(context);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    for (final emoji in Message.reactionChoices)
                      _ReactionChoice(
                        emoji: emoji,
                        selected: emoji == myReaction,
                        onTap: () =>
                            Navigator.of(context).pop(ReactAction(emoji)),
                      ),
                  ],
                ),
              ),
              const Divider(),
              const SizedBox(height: 6),
              _Item(
                icon: Icons.reply_rounded,
                label: 'Reply',
                onTap: () => Navigator.of(context).pop(const ReplyAction()),
              ),
              _Item(
                icon: Icons.content_copy_rounded,
                label: 'Copy text',
                onTap: () => Navigator.of(context).pop(const CopyAction()),
              ),
              if (canEdit)
                _Item(
                  icon: Icons.edit_rounded,
                  label: 'Edit',
                  onTap: () => Navigator.of(context).pop(const EditAction()),
                ),
              if (canDelete)
                _Item(
                  icon: Icons.delete_outline_rounded,
                  label: 'Delete for everyone',
                  color: theme.colorScheme.error,
                  onTap: () => Navigator.of(context).pop(const DeleteAction()),
                ),
            ],
          ),
        ),
      );
    },
  );

  if (picked is DeleteAction && context.mounted) {
    final sure = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (context) => AlertDialog(
        title: const Text('Delete this message?'),
        content: const Text(
          'It will be removed for both of you. This can’t be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    return sure == true ? picked : null;
  }
  return picked;
}

class _ReactionChoice extends StatelessWidget {
  const _ReactionChoice({
    required this.emoji,
    required this.selected,
    required this.onTap,
  });

  final String emoji;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: selected ? 'Remove $emoji reaction' : 'React with $emoji',
      excludeSemantics: true,
      child: Material(
        color: selected ? scheme.primaryContainer : scheme.surfaceContainer,
        shape: CircleBorder(
          side: selected
              ? BorderSide(color: scheme.primary, width: 1.6)
              : BorderSide.none,
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox.square(
            dimension: 50,
            child: Center(
              child: Text(emoji, style: const TextStyle(fontSize: 24)),
            ),
          ),
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w500),
      ),
      onTap: onTap,
    );
  }
}
