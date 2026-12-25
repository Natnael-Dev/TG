import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/media.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/format.dart';
import 'chat_common.dart';
import 'devices.dart';
import 'emoji_panel.dart';
import 'painters.dart';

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
    required this.onSticker,
    this.onLongSend,
    this.above,
  });
  final TextEditingController controller;
  final FocusNode focusNode;
  final ComposerContext? header;
  final bool editing;
  final VoidCallback onCancelHeader, onSend, onAttach;
  /// Length in seconds and the recording's media reference, null if simulated.
  final void Function(int seconds, String? media) onVoice;
  final ValueChanged<int> onSticker;
  final VoidCallback? onLongSend;

  /// Shown just above the input.
  final Widget? above;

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

  VoiceRecorder? _recorder;
  Future<bool>? _capture;
  File? _file;
  bool _simulated = false;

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
    final recorder = _recorder, capture = _capture, file = _file;
    if (recorder != null) {
      // Leaving mid-recording discards it.
      Future<void> discard() async {
        if (_recording && capture != null && await capture) {
          await recorder.cancel();
          if (file != null && file.existsSync()) file.deleteSync();
        }
        recorder.dispose();
      }

      discard().ignore();
    }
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

  // Recording uses the microphone when it can; otherwise only the length is
  // kept and the voice note is simulated.

  Future<bool> _startCapture() async {
    try {
      final file = _file = Media.newFile('m4a');
      return await (_recorder ??= ChatDevices.instance.recorder()).start(file.path);
    } catch (e) {
      debugPrint('Recording unavailable: $e');
      return false;
    }
  }

  /// Stops the microphone and returns the recording's media reference.
  Future<String?> _endCapture({required bool keep}) async {
    final capture = _capture, recorder = _recorder, file = _file;
    if (capture == null || recorder == null || !await capture) return null;
    try {
      if (keep) {
        await recorder.stop();
        if (file != null && file.existsSync() && file.lengthSync() > 0) return Media.nameOf(file);
      } else {
        await recorder.cancel();
        if (file != null && file.existsSync()) file.deleteSync();
      }
    } catch (e) {
      debugPrint('Recording failed: $e');
    }
    return null;
  }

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
      _simulated = false;
    });
    final capture = _capture = _startCapture();
    capture.then((ok) {
      if (mounted && !ok && identical(_capture, capture)) setState(() => _simulated = true);
    });
    _clock = Timer.periodic(const Duration(milliseconds: 100), (_) => setState(() => _ticks++));
  }

  void _pointerMove(PointerMoveEvent e) {
    if (!_recording || _locked) return;
    final delta = e.position - _origin;
    if (-delta.dx > _cancelDistance) {
      _finish(send: false);
      return;
    }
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
      toast(context, 'Hold to record a voice message.');
    } else if (_recording && !_locked) {
      _finish(send: true);
    }
  }

  Future<void> _finish({required bool send}) async {
    _clock?.cancel();
    final seconds = _ticks ~/ 10;
    final keep = send && seconds >= 1;
    setState(() => _recording = false);
    if (send && !keep) toast(context, 'Recording too short');
    final media = await _endCapture(keep: keep);
    if (!keep || !mounted) return;
    if (media == null) toast(context, 'Microphone unavailable: sent a simulated voice note');
    widget.onVoice(seconds, media);
  }

  Widget _iconButton(String tooltip, Widget icon, VoidCallback onPressed) => IconButton(
        tooltip: tooltip,
        style: IconButton.styleFrom(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
        constraints: const BoxConstraints.tightFor(width: 42, height: 42),
        padding: EdgeInsets.zero,
        color: context.tg.secondaryText,
        icon: icon,
        onPressed: onPressed,
      );

  Widget _input() => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        const SizedBox(width: 2),
        _iconButton(
            _emoji ? 'Keyboard' : 'Emoji',
            _emoji
                ? const Icon(Icons.keyboard_outlined, size: 25)
                : CustomPaint(
                    size: const Size.square(23), painter: StickerIconPainter(context.tg.secondaryText)),
            _toggleEmoji),
        const SizedBox(width: 2),
        Expanded(
          child: TextField(
            controller: widget.controller,
            focusNode: widget.focusNode,
            minLines: 1,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            style: TextStyle(
                fontSize: 17,
                height: 1.25,
                color: context.tg.text,
                fontFamilyFallback: emojiFallback),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Message',
              hintStyle: TextStyle(fontSize: 17, height: 1.25, color: context.tg.secondaryText),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.fromLTRB(2, 10.5, 2, 10.5),
            ),
          ),
        ),
        if (!widget.editing)
          _iconButton(
              'Attach',
              Transform.rotate(angle: 0.785, child: const Icon(Icons.attach_file, size: 25)),
              widget.onAttach),
      ]);

  Widget _recordingBar() {
    final blink = (_ticks ~/ 5).isEven;
    return SizedBox(
      height: 42,
      child: Row(children: [
        const SizedBox(width: 16),
        Icon(Icons.circle, size: 11, color: context.tg.destructive.withValues(alpha: blink ? 1 : 0.3)),
        const SizedBox(width: 8),
        Text('${durationLabel(_ticks ~/ 10)},${_ticks % 10}',
            style: TextStyle(fontSize: 16, color: context.tg.text)),
        if (_simulated) ...[
          const SizedBox(width: 6),
          Text('Simulated', style: TextStyle(fontSize: 12, color: context.tg.destructive)),
        ],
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
    // A 36 dp disc within a 42 dp target.
    Widget circle(IconData icon) => SizedBox(
          width: 42,
          height: 42,
          child: Center(
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(shape: BoxShape.circle, color: context.tg.button),
              child: Icon(icon, color: Colors.white, size: 21),
            ),
          ),
        );

    Widget child;
    if (_locked && _recording) {
      child = Semantics(
        button: true,
        label: 'Send voice message',
        child: GestureDetector(
          onTap: () => _finish(send: true),
          child: circle(Icons.send),
        ),
      );
    } else if (sendMode && !_recording) {
      child = Semantics(
        button: true,
        label: widget.editing ? 'Save edit' : 'Send',
        child: GestureDetector(
          key: const ValueKey('send'),
          onTap: widget.onSend,
          onLongPress: widget.onLongSend,
          child: circle(widget.editing ? Icons.check : Icons.send),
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
            child: circle(big ? Icons.mic : Icons.mic_none),
          ),
        ),
      );
    }
    return SizedBox(
      width: 42,
      height: 42,
      child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
        if (big)
          Positioned(
            bottom: 66,
            child: Container(
              width: 36,
              height: 50,
              decoration: BoxDecoration(color: pillColor(context), borderRadius: BorderRadius.circular(18)),
              child: Icon(Icons.lock_open, size: 20, color: context.tg.secondaryText),
            ),
          ),
        OverflowBox(
          maxWidth: 80,
          maxHeight: 80,
          child: Center(
            child: Transform.translate(
              offset: big ? const Offset(-18, -6) : Offset.zero,
              child: Transform.scale(scale: big ? 2 : 1, child: child),
            ),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final header = widget.header;
    return PopScope(
      canPop: !_emoji,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _emoji) setState(() => _emoji = false);
      },
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ?widget.above,
        SafeArea(
          top: false,
          bottom: !_emoji,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(7, 4, 7, 6),
            // Not clipped, so the recording button can swell past the pill.
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: pillColor(context),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                    color: isDark(context) ? const Color(0x14FFFFFF) : const Color(0x0F000000)),
                boxShadow: const [
                  BoxShadow(color: Color(0x1F000000), blurRadius: 3, offset: Offset(0, 1))
                ],
              ),
              child: Material(
                type: MaterialType.transparency,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  if (header != null)
                    Padding(
                      padding: const EdgeInsets.only(left: 14, top: 2),
                      child: Row(children: [
                        Icon(header.icon, color: context.tg.accent, size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(header.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: context.tg.accent,
                                    fontWeight: FontWeight.w500,
                                    fontSize: 14)),
                            Text(header.text,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: context.tg.secondaryText, fontSize: 14)),
                          ]),
                        ),
                        _iconButton(
                            'Cancel', const Icon(Icons.close, size: 24), widget.onCancelHeader),
                      ]),
                    ),
                  Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Expanded(child: _recording ? _recordingBar() : _input()),
                    _actionButton(),
                  ]),
                ]),
              ),
            ),
          ),
        ),
        if (_emoji)
          SafeArea(
              top: false,
              child: EmojiPanel(onPick: _insert, onBackspace: _backspace, onSticker: widget.onSticker)),
      ]),
    );
  }
}
