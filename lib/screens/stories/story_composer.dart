import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/media.dart';
import '../../data/store.dart';
import '../pickers.dart';
import 'story_art.dart';
import 'story_data.dart';

/// Story editor: text or a picked photo, posted as yourself or any contact.
/// The demo has no camera and says so.
class StoryComposer extends StatefulWidget {
  const StoryComposer({super.key});

  @override
  State<StoryComposer> createState() => _StoryComposerState();
}

class _StoryComposerState extends State<StoryComposer> {
  final _text = TextEditingController();
  int _palette = 3;
  String? _photo;

  /// Null posts as the local user.
  String? _author;

  bool get _empty => _text.text.trim().isEmpty && _photo == null;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _post() {
    final caption = _text.text.trim();
    if (_empty) return;
    final store = context.store;
    StoryBox.of(store).post(Story(
        caption: caption,
        palette: _palette,
        time: store.clock(),
        photo: _photo,
        authorId: store.contact(_author)?.id));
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
                      if (Media.resolve(_photo) case final file?)
                        Positioned.fill(
                          child: Image.file(file,
                              cacheWidth: 1440,
                              fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox()),
                        ),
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
                        left: 56,
                        right: 104,
                        top: 10,
                        child: Center(
                          child: ActionChip(
                            key: const Key('story-author'),
                            backgroundColor: Colors.black45,
                            side: BorderSide.none,
                            avatar: const Icon(Icons.person_outline, size: 18, color: Colors.white),
                            label: Text(context.store.contact(_author)?.name ?? 'My Story',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white)),
                            onPressed: () async {
                              final person =
                                  await pickPerson(context, me: true, title: 'Post story as');
                              if (person != null && context.mounted) {
                                setState(() =>
                                    _author = person.id == context.store.me.id ? null : person.id);
                              }
                            },
                          ),
                        ),
                      ),
                      Positioned(
                        right: 52,
                        top: 4,
                        child: IconButton(
                          key: const Key('story-photo'),
                          tooltip: _photo == null ? 'Add photo' : 'Remove photo',
                          color: Colors.white,
                          icon: Icon(_photo == null
                              ? Icons.add_photo_alternate_outlined
                              : Icons.hide_image_outlined),
                          onPressed: () async {
                            if (_photo != null) return setState(() => _photo = null);
                            final picked = await pickImage(context);
                            if (picked != null && mounted) setState(() => _photo = picked);
                          },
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
                  'This demo has no camera. Stories are saved on this device '
                  'and never uploaded.',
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
                    onPressed: _empty ? null : _post,
                    child: const Text('Post Story', style: TextStyle(fontSize: 16)),
                  ),
                ),
              ),
            ]),
          ),
        ),
      );
}
