import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/format.dart';
import 'chat_common.dart';
import 'emoji_panel.dart';

/// Title and preview shown above the input while replying or editing.
typedef ComposerContext = ({IconData icon, String title, String text});

/// Input island with emoji panel, attach button and the send / record button.
class Composer extends StatefulWidget {
  const Composer({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.header,
    required this.editing,
    required this.onCancelHeader,
    required this.onSend,
    required this.onAttach,
    required this.onVoice,
  });
  final TextEditingController controller;
  final FocusNode focusNode;
  final ComposerContext? header;
  final bool editing;
  final VoidCallback onCancelHeader, onSend, onAttach;
  final ValueChanged<int> onVoice;

  @override
  State<Composer> createState() => _ComposerState();
}

class _ComposerState extends State<Composer> {
  static const _cancelDistance = 110.0, _lockDistance = 80.0;

  bool _emoji = false, _recording = false, _locked = false;
  int _ticks = 0; // Tenths of a second recorded.
  double _slide = 0;
  Offset _origin = Offset.zero;
  Timer? _hold, _clock;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_rebuild);
    widget.focusNode.addListener(_onFocus);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_rebuild);
    widget.focusNode.removeListener(_onFocus);
    _hold?.cancel();
    _clock?.cancel();
    super.dispose();
  }

  void _rebuild() => setState(() {});

  void _onFocus() {
    if (widget.focusNode.hasFocus && _emoji) setState(() => _emoji = false);
  }

  void _toggleEmoji() {
    setState(() => _emoji = !_emoji);
    _emoji ? widget.focusNode.unfocus() : widget.focusNode.requestFocus();
  }

  void _insert(String emoji) {
    final v = widget.controller.value;
    final at = v.selection.isValid ? v.selection : TextSelection.collapsed(offset: v.text.length);
    widget.controller.value = TextEditingValue(
      text: v.text.replaceRange(at.start, at.end, emoji),
      selection: TextSelection.collapsed(offset: at.start + emoji.length),
    );
  }

  void _backspace() {
    final v = widget.controller.value;
    final end = v.selection.isValid ? v.selection.end : v.text.length;
    final start = v.selection.isValid ? v.selection.start : end;
    final before = start != end
        ? v.text.substring(0, start)
        : v.text.substring(0, end).characters.skipLast(1).toString();
    widget.controller.value = TextEditingValue(
      text: before + v.text.substring(end),
      selection: TextSelection.collapsed(offset: before.length),
    );
  }

  // Recording is simulated: only the duration is kept, no microphone is used.

  void _pointerDown(PointerDownEvent e) {
    if (_recording) return;
    _origin = e.position;
    _hold = Timer(const Duration(milliseconds: 180), _start);
  }

  void _start() {
    HapticFeedback.mediumImpact();
    setState(() {
      _recording = true;
      _locked = false;
      _ticks = 0;
      _slide = 0;
    });
    _clock = Timer.periodic(const Duration(milliseconds: 100), (_) => setState(() => _ticks++));
  }

  void _pointerMove(PointerMoveEvent e) {
    if (!_recording || _locked) return;
    final delta = e.position - _origin;
    if (-delta.dx > _cancelDistance) return _finish(send: false);
    if (-delta.dy > _lockDistance) {
      HapticFeedback.selectionClick();
      setState(() => _locked = true);
      return;
    }
    setState(() => _slide = delta.dx.clamp(-_cancelDistance, 0).toDouble());
  }

  void _pointerUp(PointerUpEvent e) {
    if (_hold?.isActive ?? false) {
      _hold!.cancel();
      toast(context, 'Hold to record. Recording is simulated.');
    } else if (_recording && !_locked) {
      _finish(send: true);
    }
  }

  void _finish({required bool send}) {
    _clock?.cancel();
    final seconds = _ticks ~/ 10;
    setState(() => _recording = false);
    if (!send) return;
    if (seconds < 1) return toast(context, 'Recording too short');
    widget.onVoice(seconds);
  }

  Widget _iconButton(String tooltip, IconData icon, VoidCallback onPressed) => IconButton(
        tooltip: tooltip,
        constraints: const BoxConstraints.tightFor(width: 44, height: 44),
        padding: EdgeInsets.zero,
        color: context.tg.secondaryText,
        icon: Icon(icon, size: 26),
        onPressed: onPressed,
      );

  Widget _input() => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        _iconButton(_emoji ? 'Keyboard' : 'Emoji',
            _emoji ? Icons.keyboard_outlined : Icons.sentiment_satisfied_alt, _toggleEmoji),
        Expanded(
          child: TextField(
            controller: widget.controller,
            focusNode: widget.focusNode,
            minLines: 1,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            style: TextStyle(fontSize: 18, color: context.tg.text, fontFamilyFallback: emojiFallback),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Message',
              hintStyle: TextStyle(fontSize: 18, color: context.tg.secondaryText),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.fromLTRB(4, 11, 4, 11),
            ),
          ),
        ),
        if (!widget.editing) _iconButton('Attach', Icons.attach_file, widget.onAttach),
      ]);

  Widget _recordingBar() {
    final blink = (_ticks ~/ 5).isEven;
    return SizedBox(
      height: 44,
      child: Row(children: [
        const SizedBox(width: 16),
        Icon(Icons.circle, size: 11, color: context.tg.destructive.withValues(alpha: blink ? 1 : 0.3)),
        const SizedBox(width: 8),
        Text('${durationLabel(_ticks ~/ 10)},${_ticks % 10}',
            style: TextStyle(fontSize: 16, color: context.tg.text)),
        Expanded(
          child: _locked
              ? Center(
                  child: TextButton(
                    onPressed: () => _finish(send: false),
                    child: Text('CANCEL', style: TextStyle(color: context.tg.destructive)),
                  ),
                )
              : Transform.translate(
                  offset: Offset(_slide / 2, 0),
                  child: Opacity(
                    opacity: (1 + _slide / _cancelDistance).clamp(0.2, 1),
                    child: Text('‹  Slide to cancel',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 15, color: context.tg.secondaryText)),
                  ),
                ),
        ),
      ]),
    );
  }

  Widget _actionButton() {
    final sendMode = widget.editing || widget.controller.text.trim().isNotEmpty;
    final big = _recording && !_locked;
    Widget circle(IconData icon, {required bool filled, double size = 44}) => AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: size,
          height: size,
          decoration: BoxDecoration(
              shape: BoxShape.circle, color: filled ? context.tg.accent : context.tg.surface),
          child: Icon(icon, color: filled ? Colors.white : context.tg.secondaryText, size: 24),
        );

    Widget child;
    if (_locked && _recording) {
      child = Semantics(
        button: true,
        label: 'Send voice message',
        child: GestureDetector(
          onTap: () => _finish(send: true),
          child: circle(Icons.send, filled: true),
        ),
      );
    } else if (sendMode && !_recording) {
      child = Semantics(
        button: true,
        label: widget.editing ? 'Save edit' : 'Send',
        child: GestureDetector(
          key: const ValueKey('send'),
          onTap: widget.onSend,
          child: circle(widget.editing ? Icons.check : Icons.send, filled: true),
        ),
      );
    } else {
      child = Semantics(
        label: 'Record voice message',
        child: Listener(
          key: const ValueKey('mic'),
          behavior: HitTestBehavior.opaque,
          onPointerDown: _pointerDown,
          onPointerMove: _pointerMove,
          onPointerUp: _pointerUp,
          onPointerCancel: (_) {
            _hold?.cancel();
            if (_recording && !_locked) _finish(send: false);
          },
          // The claim keeps the page's swipe-back from stealing the slide.
          child: GestureDetector(
            onHorizontalDragUpdate: (_) {},
            onVerticalDragUpdate: (_) {},
            child: circle(big ? Icons.mic : Icons.mic_none, filled: big),
          ),
        ),
      );
    }
    return SizedBox(
      width: 44,
      height: 44,
      child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
        if (big)
          Positioned(
            bottom: 66,
            child: Container(
              width: 36,
              height: 50,
              decoration: BoxDecoration(color: context.tg.surface, borderRadius: BorderRadius.circular(18)),
              child: Icon(Icons.lock_open, size: 20, color: context.tg.secondaryText),
            ),
          ),
        OverflowBox(
          maxWidth: 80,
          maxHeight: 80,
          child: Center(
            child: Transform.translate(
              offset: big ? const Offset(-12, -6) : Offset.zero,
              child: Transform.scale(scale: big ? 1.7 : 1, child: child),
            ),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final header = widget.header;
    final island = BoxDecoration(
      color: context.tg.surface,
      borderRadius: BorderRadius.circular(22),
      boxShadow: const [BoxShadow(color: Color(0x1F000000), blurRadius: 3, offset: Offset(0, 1))],
    );
    return PopScope(
      canPop: !_emoji,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _emoji) setState(() => _emoji = false);
      },
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        SafeArea(
          top: false,
          bottom: !_emoji,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(7, 4, 7, 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: DecoratedBox(
                  decoration: island,
                  child: Material(
                    type: MaterialType.transparency,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      if (header != null)
                        Padding(
                          padding: const EdgeInsets.only(left: 12, top: 4),
                          child: Row(children: [
                            Icon(header.icon, color: context.tg.accent, size: 22),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(header.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        color: context.tg.accent, fontWeight: FontWeight.w500, fontSize: 14)),
                                Text(header.text,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: context.tg.secondaryText, fontSize: 14)),
                              ]),
                            ),
                            _iconButton('Cancel', Icons.close, widget.onCancelHeader),
                          ]),
                        ),
                      _recording ? _recordingBar() : _input(),
                    ]),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              DecoratedBox(
                decoration: island.copyWith(boxShadow: _recording ? const [] : island.boxShadow),
                child: _actionButton(),
              ),
            ]),
          ),
        ),
        if (_emoji)
          SafeArea(top: false, child: EmojiPanel(onPick: _insert, onBackspace: _backspace)),
      ]),
    );
  }
}
