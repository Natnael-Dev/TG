import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/store.dart';
import 'story_art.dart';
import 'story_data.dart';

/// Text-only story editor. The demo has no camera and says so.
class StoryComposer extends StatefulWidget {
  const StoryComposer({super.key});

  @override
  State<StoryComposer> createState() => _StoryComposerState();
}

class _StoryComposerState extends State<StoryComposer> {
  final _text = TextEditingController();
  int _palette = 3;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _post() {
    final caption = _text.text.trim();
    if (caption.isEmpty) return;
    final store = context.store;
    StoryBox.of(store).post(Story(caption: caption, palette: _palette, time: store.clock()));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: Column(children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: StoryArt(
                    palette: _palette,
                    scene: StoryScene.plain,
                    child: Stack(children: [
                      Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(28, 64, 28, 28),
                          child: TextField(
                            key: const Key('story-text'),
                            controller: _text,
                            autofocus: true,
                            maxLines: null,
                            maxLength: 160,
                            textAlign: TextAlign.center,
                            textCapitalization: TextCapitalization.sentences,
                            cursorColor: Colors.white,
                            onChanged: (_) => setState(() {}),
                            style: const TextStyle(
                                color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700),
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              counterText: '',
                              hintText: 'Type a story…',
                              hintStyle: TextStyle(color: Colors.white70),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 4,
                        top: 4,
                        child: IconButton(
                          tooltip: 'Close',
                          color: Colors.white,
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ),
                      Positioned(
                        right: 4,
                        top: 4,
                        child: IconButton(
                          key: const Key('story-palette'),
                          tooltip: 'Change background',
                          color: Colors.white,
                          icon: const Icon(Icons.palette_outlined),
                          onPressed: () =>
                              setState(() => _palette = (_palette + 1) % storyPaletteCount),
                        ),
                      ),
                    ]),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 10, 20, 0),
                child: Text(
                  'This demo has no camera. Text stories are never uploaded and '
                  'disappear when you close the app.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white60, fontSize: 13),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    key: const Key('story-post'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF229AF0),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.white12,
                      disabledForegroundColor: Colors.white38,
                    ),
                    onPressed: _text.text.trim().isEmpty ? null : _post,
                    child: const Text('Post Story', style: TextStyle(fontSize: 16)),
                  ),
                ),
              ),
            ]),
          ),
        ),
      );
}
