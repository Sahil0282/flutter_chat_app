import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../core/time_format.dart';
import '../../data/models/message.dart';

/// One message. Swipe right to reply; long-press (or right-click on the web)
/// for reactions and actions.
class MessageBubble extends StatefulWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.mine,
    required this.firstInGroup,
    required this.lastInGroup,
    required this.onReply,
    required this.onOpenActions,
    this.status,
    this.replyAuthor,
    this.animateIn = false,
  });

  final Message message;
  final bool mine;
  final bool firstInGroup;
  final bool lastInGroup;
  final String? status;
  final String? replyAuthor;
  final bool animateIn;
  final VoidCallback onReply;
  final VoidCallback onOpenActions;

  static const double replyThreshold = 56;

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble>
    with TickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: widget.animateIn ? 0 : 1,
  );
  late final AnimationController _drag = AnimationController(
    vsync: this,
    lowerBound: 0,
    upperBound: 1,
    duration: const Duration(milliseconds: 240),
  );
  bool _armed = false;

  @override
  void initState() {
    super.initState();
    if (widget.animateIn) unawaited(_entrance.forward());
  }

  @override
  void dispose() {
    _entrance.dispose();
    _drag.dispose();
    super.dispose();
  }

  // Drag distance in px, with resistance past the threshold.
  double get _dx => _drag.value * MessageBubble.replyThreshold * 1.4;

  void _onDragUpdate(DragUpdateDetails d) {
    if (widget.message.deleted) return;
    final raw = (_dx + d.delta.dx).clamp(
      0.0,
      MessageBubble.replyThreshold * 1.4,
    );
    _drag.value = raw / (MessageBubble.replyThreshold * 1.4);
    final armed = raw >= MessageBubble.replyThreshold;
    if (armed && !_armed) unawaited(HapticFeedback.selectionClick());
    _armed = armed;
  }

  void _onDragEnd(DragEndDetails _) {
    if (_armed) widget.onReply();
    _armed = false;
    unawaited(_drag.animateBack(0, curve: Curves.easeOutCubic));
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.message;
    final theme = Theme.of(context);
    final palette = ChatPalette.of(context);
    final mine = widget.mine;
    // Deleted messages lose their colour so they read as an absence.
    final bg = m.deleted
        ? Colors.transparent
        : (mine ? palette.ownBubble : palette.otherBubble);
    final fg = m.deleted
        ? palette.muted
        : (mine ? palette.onOwnBubble : palette.onOtherBubble);

    const big = Radius.circular(20);
    const tight = Radius.circular(6);
    final radius = BorderRadius.only(
      topLeft: !mine && !widget.firstInGroup ? tight : big,
      bottomLeft: !mine ? tight : big,
      topRight: mine && !widget.firstInGroup ? tight : big,
      bottomRight: mine ? tight : big,
    );

    final time = m.sentAt == null ? '' : TimeFormat.bubbleTime(m.sentAt!);
    final footer = Text(
      [
        if (m.editedAt != null && !m.deleted) 'edited',
        time,
      ].where((s) => s.isNotEmpty).join(' · '),
      style: TextStyle(
        fontSize: 11.5,
        height: 1.2,
        color: fg.withValues(alpha: 0.72),
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );

    final Widget body = m.deleted
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.block_rounded,
                size: 16,
                color: fg.withValues(alpha: 0.7),
              ),
              const SizedBox(width: 6),
              Text(
                'Message deleted',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: fg.withValues(alpha: 0.75),
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          )
        : Text(m.text, style: theme.textTheme.bodyLarge?.copyWith(color: fg));

    final bubble = Container(
      padding: const EdgeInsets.fromLTRB(14, 9, 12, 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radius,
        border: m.deleted ? Border.all(color: theme.colorScheme.outline) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (m.replyTo != null && !m.deleted)
            _ReplyQuote(
              author: widget.replyAuthor ?? '',
              text: m.replyTo!.text,
              color: fg,
            ),
          Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 10,
            children: [
              body,
              Padding(padding: const EdgeInsets.only(top: 4), child: footer),
            ],
          ),
        ],
      ),
    );

    final counts = m.deleted ? const <String, int>{} : m.reactionCounts;

    final column = Column(
      crossAxisAlignment: mine
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        bubble,
        if (counts.isNotEmpty)
          Transform.translate(
            offset: const Offset(0, -6),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: _Reactions(counts: counts, onTap: widget.onOpenActions),
            ),
          ),
        if (widget.status != null)
          Padding(
            padding: EdgeInsets.only(top: counts.isNotEmpty ? 0 : 4, right: 4),
            child: Text(
              widget.status!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: widget.status == 'Seen'
                    ? theme.colorScheme.primary
                    : palette.muted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = math.min(constraints.maxWidth * 0.78, 520.0);
        return AnimatedBuilder(
          animation: Listenable.merge([_entrance, _drag]),
          builder: (context, child) {
            final t = Curves.easeOutCubic.transform(_entrance.value);
            final dx = _dx;
            return Padding(
              padding: EdgeInsets.only(top: widget.firstInGroup ? 10 : 2),
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  // Reply icon revealed by the swipe.
                  Opacity(
                    opacity: (dx / MessageBubble.replyThreshold).clamp(
                      0.0,
                      1.0,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Icon(
                        Icons.reply_rounded,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  Transform.translate(
                    offset: Offset(
                      dx + (mine ? 18 : -18) * (1 - t),
                      14 * (1 - t),
                    ),
                    child: Opacity(
                      opacity: t,
                      child: Transform.scale(
                        scale: 0.96 + 0.04 * t,
                        alignment: mine
                            ? Alignment.bottomRight
                            : Alignment.bottomLeft,
                        child: child,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
          child: Align(
            alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Semantics(
                label:
                    '${mine ? 'You' : 'They'} said: '
                    '${m.deleted ? 'message deleted' : m.text}. $time'
                    '${widget.status != null ? '. ${widget.status}' : ''}',
                onLongPressHint: 'reactions and actions',
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onLongPress: widget.onOpenActions,
                  onSecondaryTapUp: (_) => widget.onOpenActions(),
                  onHorizontalDragUpdate: _onDragUpdate,
                  onHorizontalDragEnd: _onDragEnd,
                  dragStartBehavior: DragStartBehavior.down,
                  child: column,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ReplyQuote extends StatelessWidget {
  const _ReplyQuote({
    required this.author,
    required this.text,
    required this.color,
  });

  final String author;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6, top: 2),
      padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            author,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            text.isEmpty ? 'Message deleted' : text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color.withValues(alpha: 0.85),
              fontSize: 13.5,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _Reactions extends StatelessWidget {
  const _Reactions({required this.counts, required this.onTap});

  final Map<String, int> counts;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = counts.entries
        .map((e) => e.value > 1 ? '${e.key} ${e.value}' : e.key)
        .join(' ');
    return Material(
      color: theme.colorScheme.surfaceContainerLowest,
      shape: StadiumBorder(
        side: BorderSide(color: theme.scaffoldBackgroundColor, width: 2),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}

/// "Someone is typing" as three breathing dots in a bubble.
class TypingBubble extends StatefulWidget {
  const TypingBubble({super.key});

  @override
  State<TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<TypingBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _c.stop();
    } else if (!_c.isAnimating) {
      unawaited(_c.repeat());
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = ChatPalette.of(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        label: 'typing',
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: palette.otherBubble,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
              bottomRight: Radius.circular(20),
              bottomLeft: Radius.circular(6),
            ),
          ),
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: 5),
                  _dot(palette, i),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dot(ChatPalette palette, int i) {
    final phase = (_c.value - i * 0.16) % 1.0;
    final wave = math.max(0.0, math.sin(phase * math.pi * 2));
    return Transform.translate(
      offset: Offset(0, -3 * wave),
      child: Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(
          color: palette.muted.withValues(alpha: 0.45 + 0.55 * wave),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

class DaySeparator extends StatelessWidget {
  const DaySeparator({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 6),
      child: Center(
        child: Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: ChatPalette.of(context).muted,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
}
