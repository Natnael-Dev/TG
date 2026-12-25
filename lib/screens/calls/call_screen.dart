import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../widgets/common.dart';
import '../../widgets/format.dart';

/// Simulated call UI; no audio or video is transmitted.
///
/// The fake peer answers after [ringing]. With [incoming] the local user
/// accepts or declines, and the call is missed after [unanswered]. Leaving by
/// any route ends the call and writes one [CallRecord].
class CallScreen extends StatefulWidget {
  const CallScreen({super.key, required this.contactId, this.video = false, this.incoming = false});
  final String contactId;
  final bool video, incoming;

  static const ringing = Duration(seconds: 3);
  static const unanswered = Duration(seconds: 30);

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  Timer? _answer, _tick;
  bool _connected = false, _ended = false, _muted = false, _speaker = false;
  late bool _video = widget.video;
  int _seconds = 0;

  @override
  void initState() {
    super.initState();
    _answer = widget.incoming
        ? Timer(CallScreen.unanswered, _end)
        : Timer(CallScreen.ringing, _connect);
  }

  void _connect() {
    _answer?.cancel();
    setState(() => _connected = true);
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _seconds++));
  }

  @override
  void dispose() {
    _answer?.cancel();
    _tick?.cancel();
    super.dispose();
  }

  void _end() {
    if (_ended) return;
    _ended = true;
    _answer?.cancel();
    _tick?.cancel();
    final store = context.store;
    if (store.contact(widget.contactId) != null) {
      store.addCall(CallRecord(
          contactId: widget.contactId,
          time: store.clock(),
          outgoing: !widget.incoming,
          missed: widget.incoming && !_connected,
          video: widget.video,
          duration: _seconds));
    }
    // Only ever this route: something may have been pushed on top of it.
    final navigator = Navigator.of(context);
    final route = ModalRoute.of(context)!;
    route.isCurrent ? navigator.pop() : navigator.removeRoute(route);
  }

  Widget _control(IconData icon, String label, VoidCallback onTap, {bool active = false, Color? color}) =>
      Semantics(
        button: true,
        toggled: color == null ? active : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Material(
              color: color ?? (active ? Colors.white : const Color(0x33FFFFFF)),
              shape: const CircleBorder(),
              child: InkWell(
                key: ValueKey('call-$label'),
                customBorder: const CircleBorder(),
                onTap: onTap,
                child: SizedBox.square(
                  dimension: 62,
                  child: Icon(icon, size: 28, color: active ? const Color(0xFF2B3A67) : Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final name = context.store.contact(widget.contactId)?.name ?? 'Unknown';
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _end();
      },
      child: DarkSystemBars(
        child: Scaffold(
        body: AnimatedContainer(
          duration: const Duration(milliseconds: 600),
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: _connected
                  ? const [Color(0xFF1B6F63), Color(0xFF2D4F86)]
                  : const [Color(0xFF3B4A8C), Color(0xFF6A3F86)],
            ),
          ),
          child: SafeArea(
            // Scrolls only when large text leaves no room (small phones).
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: IconButton(
                            tooltip: 'End call and go back',
                            icon: const Icon(Icons.arrow_back, color: Colors.white),
                            onPressed: _end,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0x40000000),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Text(
                            'Simulated call: no audio or video is sent',
                            style: TextStyle(color: Colors.white, fontSize: 13),
                          ),
                        ),
                        const Spacer(),
                        Avatar(id: widget.contactId, name: name, size: 136),
                        const SizedBox(height: 22),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Text(
                            name,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _connected
                              ? durationLabel(_seconds)
                              : widget.incoming
                                  ? 'Incoming ${widget.video ? 'video ' : ''}call…'
                                  : 'Ringing…',
                          style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 16),
                        ),
                        if (_video) ...[
                          const SizedBox(height: 8),
                          const Text(
                            'Camera preview is not available in the simulation',
                            style: TextStyle(color: Color(0x99FFFFFF), fontSize: 13),
                          ),
                        ],
                        const Spacer(flex: 2),
                        if (widget.incoming && !_connected)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _control(Icons.call_end, 'Decline', _end, color: const Color(0xFFE8484C)),
                              _control(widget.video ? Icons.videocam : Icons.call, 'Accept', _connect,
                                  color: const Color(0xFF3FAE62)),
                            ],
                          )
                        else
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _control(
                              _speaker ? Icons.volume_up : Icons.volume_down,
                              'Speaker',
                              () => setState(() => _speaker = !_speaker),
                              active: _speaker,
                            ),
                            _control(
                              _video ? Icons.videocam : Icons.videocam_off,
                              'Video',
                              () => setState(() => _video = !_video),
                              active: _video,
                            ),
                            _control(
                              _muted ? Icons.mic_off : Icons.mic,
                              'Mute',
                              () => setState(() => _muted = !_muted),
                              active: _muted,
                            ),
                            _control(Icons.call_end, 'End', _end, color: const Color(0xFFE8484C)),
                          ],
                        ),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      )),
    );
  }
}
