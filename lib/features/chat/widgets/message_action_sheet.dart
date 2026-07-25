import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../models/message_model.dart';

enum MessageAction { react, reply, forward, copy, pin, delete, more }

/// Shows the WhatsApp-style message action card anchored next to the
/// long-pressed message at [anchor] (a global position), instead of
/// centering it in the middle of the screen.
Future<void> showMessageActionSheet(
  BuildContext context, {
  required MessageModel message,
  required bool isMine,
  required Offset anchor,
  required ValueChanged<MessageAction> onAction,
  required ValueChanged<String> onReaction,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss message actions',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (_, _, _) {
      return _MessageActionOverlay(
        message: message,
        isMine: isMine,
        anchor: anchor,
        onAction: onAction,
        onReaction: onReaction,
      );
    },
    transitionBuilder: (_, animation, _, child) {
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: .94, end: 1).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          ),
          alignment: Alignment.center,
          child: child,
        ),
      );
    },
  );
}

class _MessageActionOverlay extends StatelessWidget {
  const _MessageActionOverlay({
    required this.message,
    required this.isMine,
    required this.anchor,
    required this.onAction,
    required this.onReaction,
  });

  final MessageModel message;
  final bool isMine;
  final Offset anchor;
  final ValueChanged<MessageAction> onAction;
  final ValueChanged<String> onReaction;

  static const _cardWidth = 300.0;

  @override
  Widget build(BuildContext context) {
    const quickReactions = <String>[
      '\u{2764}\u{FE0F}',
      '\u{1F602}',
      '\u{1F62E}',
      '\u{1F622}',
      '\u{1F64F}',
    ];

    final screenSize = MediaQuery.sizeOf(context);
    final safeTop = MediaQuery.paddingOf(context).top + 12;
    final safeBottom = MediaQuery.paddingOf(context).bottom + 12;

    // Anchor the card just below (or, if there isn't room, just above)
    // where the message was long-pressed - never in the middle of the
    // screen, matching how WhatsApp positions its context menu.
    const estimatedCardHeight = 280.0;
    final showBelow = anchor.dy + estimatedCardHeight < screenSize.height - safeBottom;
    final top = showBelow
        ? anchor.dy + 12
        : (anchor.dy - estimatedCardHeight - 12).clamp(safeTop, screenSize.height);

    double left = isMine
        ? anchor.dx - _cardWidth + 24
        : anchor.dx - 24;
    left = left.clamp(12.0, screenSize.width - _cardWidth - 12.0);

    return Stack(
      children: [
        Positioned(
          left: left,
          top: top,
          child: Material(
            type: MaterialType.transparency,
            child: Container(
              width: _cardWidth,
              constraints: BoxConstraints(
                maxHeight: screenSize.height * .60,
              ),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF29232F),
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(color: Colors.black45, blurRadius: 28),
                ],
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: quickReactions
                          .map(
                            (emoji) => InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () {
                                Navigator.pop(context);
                                onReaction(emoji);
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Text(
                                  emoji,
                                  style: const TextStyle(fontSize: 25),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const Divider(color: Colors.white12),
                    Wrap(
                      children: [
                        _Action(Icons.reply_rounded, 'Reply', MessageAction.reply),
                        _Action(Icons.forward_rounded, 'Forward', MessageAction.forward),
                        _Action(Icons.copy_rounded, 'Copy', MessageAction.copy),
                        _Action(
                          Icons.push_pin_rounded,
                          message.pinnedAt == null ? 'Pin' : 'Unpin',
                          MessageAction.pin,
                        ),
                        if (isMine)
                          const _Action(
                            Icons.delete_outline_rounded,
                            'Delete',
                            MessageAction.delete,
                            danger: true,
                          ),
                        const _Action(Icons.more_horiz_rounded, 'More', MessageAction.more),
                      ].map(
                        (action) => GestureDetector(
                          onTap: () {
                            Navigator.pop(context);
                            onAction(action.value);
                          },
                          child: action,
                        ),
                      ).toList(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Action extends StatelessWidget {
  const _Action(this.icon, this.label, this.value, {this.danger = false});
  final IconData icon;
  final String label;
  final MessageAction value;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? Colors.redAccent : AppColors.heart;
    return SizedBox(
      width: 98,
      height: 78,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 6),
          Text(label, style: TextStyle(fontSize: 12, color: danger ? color : Colors.white)),
        ],
      ),
    );
  }
}