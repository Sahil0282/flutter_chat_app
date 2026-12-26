import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/validators.dart';
import '../../widgets/common.dart';
import 'conversation_controller.dart';

/// The message field. Enter sends on keyboards, Shift+Enter adds a line.
/// The text is cleared the moment you send: the message shows up straight
/// away from the local cache and is marked "Sending…" until the server
/// confirms it.
class Composer extends StatefulWidget {
  const Composer({super.key, required this.otherName});

  final String otherName;

  @override
  State<Composer> createState() => ComposerState();
}

class ComposerState extends State<Composer> {
  final _text = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void focus() => _focus.requestFocus();

  void setText(String value) {
    _text.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    focus();
  }

  void sendText(String value) {
    context.read<ConversationController>().submit(value, onError: _onFailed);
  }

  void _send() {
    final controller = context.read<ConversationController>();
    final sent = controller.submit(_text.text, onError: _onFailed);
    if (sent) _text.clear();
    focus();
  }

  void _onFailed(String text) {
    if (!mounted) return;
    showMessage(
      context,
      'Couldn’t send your message.',
      action: SnackBarAction(label: 'Retry', onPressed: () => sendText(text)),
    );
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.enter &&
        !HardwareKeyboard.instance.isShiftPressed) {
      _send();
      return KeyEventResult.handled;
    }
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      final c = context.read<ConversationController>();
      if (c.editing != null) _text.clear();
      c.cancelDraftMode();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ConversationController>();
    final theme = Theme.of(context);
    final canSend = Validators.cleanMessage(_text.text) != null;
    final nearLimit = _text.text.length > Validators.maxMessage - 200;

    String? bannerTitle;
    String? bannerText;
    if (c.editing != null) {
      bannerTitle = 'Editing message';
      bannerText = c.editing!.text;
    } else if (c.replyTo != null) {
      bannerTitle = c.replyTo!.senderId == c.me
          ? 'Replying to yourself'
          : 'Replying to ${widget.otherName}';
      bannerText = c.replyTo!.text;
    }

    return Material(
      color: theme.scaffoldBackgroundColor,
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedSize(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    child: bannerTitle == null
                        ? const SizedBox(width: double.infinity)
                        : _DraftBanner(
                            title: bannerTitle,
                            text: bannerText ?? '',
                            icon: c.editing != null
                                ? Icons.edit_rounded
                                : Icons.reply_rounded,
                            onClose: () {
                              if (c.editing != null) _text.clear();
                              c.cancelDraftMode();
                            },
                          ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Focus(
                          onKeyEvent: _onKey,
                          child: TextField(
                            controller: _text,
                            focusNode: _focus,
                            minLines: 1,
                            maxLines: 6,
                            maxLength: Validators.maxMessage,
                            maxLengthEnforcement: MaxLengthEnforcement.enforced,
                            textCapitalization: TextCapitalization.sentences,
                            keyboardType: TextInputType.multiline,
                            onChanged: c.onDraftChanged,
                            decoration: InputDecoration(
                              hintText: 'Message',
                              counterText: nearLimit ? null : '',
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 13,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24),
                                borderSide: BorderSide.none,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24),
                                borderSide: BorderSide.none,
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24),
                                borderSide: BorderSide(
                                  color: theme.colorScheme.primary,
                                  width: 1.4,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Padding(
                        padding: EdgeInsets.only(bottom: nearLimit ? 22 : 0),
                        child: AnimatedScale(
                          scale: canSend ? 1 : 0.9,
                          duration: const Duration(milliseconds: 140),
                          child: IconButton.filled(
                            tooltip: c.editing != null ? 'Save' : 'Send',
                            iconSize: 22,
                            style: IconButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              disabledBackgroundColor:
                                  theme.colorScheme.surfaceContainer,
                              disabledForegroundColor:
                                  theme.colorScheme.onSurfaceVariant,
                            ),
                            onPressed: canSend ? _send : null,
                            icon: Icon(
                              c.editing != null
                                  ? Icons.check_rounded
                                  : Icons.arrow_upward_rounded,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DraftBanner extends StatelessWidget {
  const _DraftBanner({
    required this.title,
    required this.text,
    required this.icon,
    required this.onClose,
  });

  final String title;
  final String text;
  final IconData icon;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Cancel',
            icon: const Icon(Icons.close_rounded, size: 20),
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}
