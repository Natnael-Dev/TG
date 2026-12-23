import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/tg_theme.dart';
import 'stickers.dart';

const _categories = <(IconData, String, String)>[
  (Icons.emoji_emotions_outlined, 'Smileys', '😀 😃 😄 😁 😆 😅 🤣 😂 🙂 😉 😊 😇 🥰 😍 🤩 😘 😋 😛 😜 🤪 🤗 🤭 🤫 🤔 🤐 😐 😑 😶 😏 😒 🙄 😬 😌 😔 😪 😴 😷 🤒 🥵 🥶 🥳 😎 🤓 😕 😟 😮 😲 🥺 😢 😭 😱 😤 😡 🤯'),
  (Icons.back_hand_outlined, 'Gestures', '👋 🤚 ✋ 🖖 👌 🤏 🤞 🤟 🤘 🤙 👈 👉 👆 👇 👍 👎 ✊ 👊 🤛 🤜 👏 🙌 👐 🤝 🙏 💪 👀 🧠'),
  (Icons.favorite_border, 'Hearts', '🧡 💛 💚 💙 💜 🖤 🤍 🤎 💔 💕 💞 💓 💗 💖 💘 💝 🔥 ✨ ⭐ 🌟 💫 💥 💯 🎉 🎊 🎈 🎁 🏆'),
  (Icons.pets_outlined, 'Nature', '🐶 🐱 🐭 🐹 🐰 🦊 🐻 🐼 🐨 🐯 🦁 🐮 🐷 🐸 🐵 🐔 🐧 🐦 🦆 🦉 🐝 🦋 🐢 🐙 🌵 🌲 🌴 🌱 🍀 🌸 🌻 🌞 🌙 🌈'),
  (Icons.local_cafe_outlined, 'Food', '🍏 🍎 🍐 🍊 🍋 🍌 🍉 🍇 🍓 🍒 🍑 🥝 🍅 🥑 🥕 🌽 🍞 🧀 🍳 🍔 🍟 🍕 🌮 🍣 🍜 🍦 🍩 🍪 🎂 🍫 ☕ 🍵 🍺 🥂'),
];

/// Emoji keyboard replacement shown below the input field.
class EmojiPanel extends StatefulWidget {
  const EmojiPanel({super.key, required this.onPick, required this.onBackspace, required this.onSticker});
  final ValueChanged<String> onPick;
  final ValueChanged<int> onSticker;
  final VoidCallback onBackspace;

  static const height = 290.0;

  @override
  State<EmojiPanel> createState() => _EmojiPanelState();
}

class _EmojiPanelState extends State<EmojiPanel> {
  static final List<String> _recent = [];
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final sticker = _tab == _categories.length;
    final (_, label, all) = _categories[sticker ? 0 : _tab];
    Widget grid(List<String> emoji) => SliverGrid.count(
          crossAxisCount: 8,
          children: [
            for (final e in emoji)
              InkResponse(
                onTap: () {
                  widget.onPick(e);
                  if (!_recent.contains(e)) _recent.insert(0, e);
                  if (_recent.length > 16) _recent.removeLast();
                },
                child: Center(child: Text(e, style: const TextStyle(fontSize: 27))),
              ),
          ],
        );
    Widget title(String text) => SliverPadding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
          sliver: SliverToBoxAdapter(
            child: Text(text,
                style: TextStyle(color: context.tg.secondaryText, fontSize: 14, fontWeight: FontWeight.w500)),
          ),
        );
    return Material(
      color: context.tg.surface,
      child: SizedBox(
        // Leaves room for the composer on short (landscape) screens.
        height: math.min(EmojiPanel.height, MediaQuery.sizeOf(context).height * 0.45),
        child: Column(children: [
          Expanded(
            child: sticker
                ? GridView.count(
                    crossAxisCount: 4,
                    padding: const EdgeInsets.all(8),
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    children: [
                      for (var i = 0; i < stickers.length; i++)
                        InkResponse(
                          key: ValueKey('sticker-$i'),
                          onTap: () => widget.onSticker(i),
                          child: Center(child: StickerArt(i, size: 70)),
                        ),
                    ],
                  )
                : CustomScrollView(key: ValueKey(_tab), slivers: [
              if (_tab == 0 && _recent.isNotEmpty) ...[title('Recently used'), grid(_recent.toList())],
              title(label),
              grid(all.split(' ')),
            ]),
          ),
          const Divider(height: 1),
          Row(children: [
            for (var i = 0; i < _categories.length; i++)
              Expanded(
                child: IconButton(
                  tooltip: _categories[i].$2,
                  color: i == _tab ? context.tg.accent : context.tg.secondaryText,
                  icon: Icon(_categories[i].$1),
                  onPressed: () => setState(() => _tab = i),
                ),
              ),
            Expanded(
              child: IconButton(
                tooltip: 'Stickers',
                color: sticker ? context.tg.accent : context.tg.secondaryText,
                icon: const Icon(Icons.sticky_note_2_outlined),
                onPressed: () => setState(() => _tab = _categories.length),
              ),
            ),
            Expanded(
              child: IconButton(
                tooltip: 'Backspace',
                color: context.tg.secondaryText,
                icon: const Icon(Icons.backspace_outlined),
                onPressed: widget.onBackspace,
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
