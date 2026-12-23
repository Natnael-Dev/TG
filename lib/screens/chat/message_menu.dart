import 'dart:ui';

import 'package:flutter/material.dart';

import '../../theme/tg_theme.dart';
import 'chat_common.dart';

enum MessageAction { reply, copy, edit, time, customize, pin, forward, select, delete }

/// Result of the long-press menu: either an action or a reaction.
typedef MenuResult = ({MessageAction? action, String? reaction});

Future<MenuResult?> showMessageMenu(
  BuildContext context, {
  required Offset anchor,
  required List<(MessageAction, IconData, String)> items,
  required bool reactions,
}) =>
    showGeneralDialog<MenuResult>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close menu',
      barrierColor: const Color(0x4D000000),
      transitionDuration: const Duration(milliseconds: 190),
      transitionBuilder: (context, a, _, child) => Stack(children: [
        Positioned.fill(
          child: IgnorePointer(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8 * a.value, sigmaY: 8 * a.value),
              child: const SizedBox.expand(),
            ),
          ),
        ),
        FadeTransition(
          opacity: a,
          child: ScaleTransition(
              scale: Tween(begin: 0.9, end: 1.0)
                  .animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)),
              child: child),
        ),
      ]),
      pageBuilder: (context, _, _) => SafeArea(
        child: CustomSingleChildLayout(
          delegate: _AnchorLayout(anchor, MediaQuery.paddingOf(context).top),
          child: EmojiText(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (reactions) const _ReactionBar(),
              const SizedBox(height: 8),
              Flexible(
                child: Material(
                  color: context.tg.surface,
                  elevation: 6,
                  borderRadius: BorderRadius.circular(14),
                  clipBehavior: Clip.antiAlias,
                  child: SizedBox(
                    width: 220,
                    child: SingleChildScrollView(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        for (final (action, icon, label) in items) ...[
                          if (action == MessageAction.select)
                            Container(height: 6, color: context.tg.sectionGap),
                          InkWell(
                            onTap: () => Navigator.pop<MenuResult>(context, (action: action, reaction: null)),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                              child: Row(children: [
                                Expanded(
                                  child: Text(label,
                                      style: TextStyle(
                                          fontSize: 16,
                                          color: action == MessageAction.delete
                                              ? context.tg.destructive
                                              : context.tg.text)),
                                ),
                                Icon(icon,
                                    size: 22,
                                    color: action == MessageAction.delete
                                        ? context.tg.destructive
                                        : context.tg.secondaryText),
                              ]),
                            ),
                          ),
                        ],
                      ]),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );

const _moreReactions = [
  '👎', '🥰', '👏', '🤔', '😱', '🤬', '🎃', '🤩', '🙏', '👌', '🤝', '💯',
  '⚡', '🏆', '💔', '🤗', '😐', '🍓', '🍾', '💋', '😈', '😴', '🤓', '👻',
];

/// Quick reactions; the chevron expands to a larger grid.
class _ReactionBar extends StatefulWidget {
  const _ReactionBar();
  @override
  State<_ReactionBar> createState() => _ReactionBarState();
}

class _ReactionBarState extends State<_ReactionBar> {
  bool _expanded = false;

  Widget _emoji(String r) => InkResponse(
        onTap: () => Navigator.pop<MenuResult>(context, (action: null, reaction: r)),
        child: SizedBox(
          width: 37,
          height: 38,
          child: Center(child: Text(r, style: const TextStyle(fontSize: 25))),
        ),
      );

  @override
  Widget build(BuildContext context) => Material(
        color: context.tg.surface,
        elevation: 6,
        borderRadius: BorderRadius.circular(24),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: _expanded
                ? SizedBox(
                    width: 37 * 8,
                    child: Wrap(children: [for (final r in [...quickReactions, ..._moreReactions]) _emoji(r)]),
                  )
                // Shrinks on narrow phones.
                : FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                    for (final r in quickReactions) _emoji(r),
                    IconButton(
                      tooltip: 'More reactions',
                      constraints: const BoxConstraints.tightFor(width: 34, height: 34),
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.expand_more),
                      onPressed: () => setState(() => _expanded = true),
                    ),
                  ])),
          ),
        ),
      );
}

/// Places the menu near the press point while keeping it on screen.
class _AnchorLayout extends SingleChildLayoutDelegate {
  _AnchorLayout(this.anchor, this.topInset);
  final Offset anchor;
  final double topInset;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen().deflate(const EdgeInsets.all(8));

  @override
  Offset getPositionForChild(Size size, Size child) => Offset(
        (anchor.dx - child.width / 2).clamp(8, size.width - child.width - 8),
        (anchor.dy - topInset - 60).clamp(8, size.height - child.height - 8),
      );

  @override
  bool shouldRelayout(_AnchorLayout old) => old.anchor != anchor;
}
