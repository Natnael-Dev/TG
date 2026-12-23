import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../data/store.dart';

/// Scenery drawn by [StoryArt]. [plain] is the backdrop for text stories.
enum StoryScene { plain, dunes, peaks, orbit, waves, confetti }

/// Number of colour pairs a story can use.
const storyPaletteCount = 6;

class Story {
  Story({
    required this.caption,
    required this.palette,
    required this.time,
    this.scene = StoryScene.plain,
    this.photo,
    this.authorId,
  });

  final String caption;
  final int palette;
  final DateTime time;
  final StoryScene scene;

  /// A [Media] reference shown full screen behind the caption.
  final String? photo;

  /// The contact who posted; null for the user's own.
  final String? authorId;

  /// Where a posted story is saved; null for sample stories.
  String? key;

  /// The flag saved while this story is liked.
  String get likeKey => '$_likePrefix${key ?? '$authorId:$caption'}';
}

/// One author's stories. [contactId] is null for the user's own.
class StoryReel {
  const StoryReel({required this.contactId, required this.name, required this.stories});

  final String? contactId;
  final String name;
  final List<Story> stories;

  bool get mine => contactId == null;
}

// The store persists only toggle keys, so each posted story is one key.
const _prefix = 'story=';

const _likePrefix = 'like:';

bool isStoryKey(String key) => key.startsWith(_prefix);

bool isLikeKey(String key) => key.startsWith(_likePrefix);

Iterable<String> storyKeys(AppStore store) =>
    store.toggles.keys.where((k) => isStoryKey(k) && store.toggle(k, fallback: false));

void removeStories(AppStore store) =>
    store.toggles.removeWhere((k, _) => isStoryKey(k) || isLikeKey(k));

/// Sample stories, which live in memory, plus the saved ones posted here.
class StoryBox extends ChangeNotifier {
  StoryBox._(this._store) {
    final now = _store.clock();
    Story s(String author, int minutes, int palette, StoryScene scene, String caption) => Story(
        authorId: author,
        caption: caption,
        palette: palette,
        scene: scene,
        time: now.subtract(Duration(minutes: minutes)));
    seeded = {
      'c1': [
        s('c1', 24, 0, StoryScene.peaks, 'Made it to the ridge before sunrise'),
        s('c1', 18, 1, StoryScene.waves, 'Coffee tastes better up here'),
      ],
      'c2': [s('c2', 65, 2, StoryScene.orbit, 'Late night with the telescope')],
      'c3': [s('c3', 180, 3, StoryScene.confetti, 'The studio is officially open')],
      'c4': [s('c4', 300, 4, StoryScene.dunes, 'Long road, good playlist')],
      'c5': [s('c5', 540, 5, StoryScene.waves, 'Sea was freezing. Worth it.')],
    };
  }

  // Keyed on the account object, which the store replaces on sign out.
  static final Expando<StoryBox> _boxes = Expando();

  static StoryBox of(AppStore store) => _boxes[store.me] ??= StoryBox._(store);

  final AppStore _store;
  late final Map<String, List<Story>> seeded;
  final Map<String, Story> _saved = {};

  /// Posted stories, oldest first.
  List<Story> get _posted {
    final list = <Story>[];
    for (final key in storyKeys(_store)) {
      try {
        final story = _saved[key] ??= _decode(key);
        list.add(story);
      } catch (e) {
        debugPrint('Skipping unreadable story: $e');
      }
    }
    return list..sort((a, b) => a.time.compareTo(b.time));
  }

  static Story _decode(String key) {
    final j = jsonDecode(key.substring(_prefix.length)) as Map<String, dynamic>;
    return Story(
      authorId: j['author'],
      caption: j['caption'],
      palette: j['palette'],
      time: DateTime.parse(j['time']),
      photo: j['photo'],
    )..key = key;
  }

  List<Story> get mine => _posted.where((s) => s.authorId == null).toList();

  void post(Story story) {
    final key = _prefix +
        jsonEncode({
          'id': _store.newId(),
          'author': story.authorId,
          'caption': story.caption,
          'palette': story.palette,
          'time': story.time.toIso8601String(),
          'photo': story.photo,
        });
    // A new story shows the contact as unseen again.
    _store.seenStories.remove(story.authorId);
    _store.setToggle(key, true);
    notifyListeners();
  }

  void remove(Story story) {
    _store.toggles.remove(story.key);
    _store.toggles.remove(story.likeKey);
    _saved.remove(story.key);
    _store.setToggle('${_prefix}removed', false); // persists and notifies
    notifyListeners();
  }

  /// Contacts with stories: unseen first, blocked contacts left out.
  List<StoryReel> reels(AppStore store) {
    final posted = _posted.where((s) => s.authorId != null).toList();
    final authors = <String>{for (final s in posted.reversed) s.authorId!, ...seeded.keys};
    final all = [
      for (final id in authors)
        if (store.contact(id) case final c? when !store.blocked.contains(c.id))
          StoryReel(contactId: c.id, name: c.name, stories: [
            ...?seeded[id],
            ...posted.where((s) => s.authorId == id),
          ]),
    ];
    return [
      ...all.where((r) => !store.seenStories.contains(r.contactId)),
      ...all.where((r) => store.seenStories.contains(r.contactId)),
    ];
  }
}

String storyAge(DateTime time, DateTime now) {
  final d = now.difference(time);
  if (d.inMinutes < 1) return 'just now';
  if (d.inHours < 1) return '${d.inMinutes}m ago';
  return '${d.inHours}h ago';
}
