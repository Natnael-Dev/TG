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
  });

  final String caption;
  final int palette;
  final DateTime time;
  final StoryScene scene;
  bool liked = false;
}

/// One author's stories. [contactId] is null for the user's own.
class StoryReel {
  const StoryReel({required this.contactId, required this.name, required this.stories});

  final String? contactId;
  final String name;
  final List<Story> stories;

  bool get mine => contactId == null;
}

/// Stories are demo content that lives only in memory.
class StoryBox extends ChangeNotifier {
  StoryBox._(DateTime now) {
    Story s(int minutes, int palette, StoryScene scene, String caption) => Story(
        caption: caption,
        palette: palette,
        scene: scene,
        time: now.subtract(Duration(minutes: minutes)));
    seeded = {
      'c1': [
        s(24, 0, StoryScene.peaks, 'Made it to the ridge before sunrise'),
        s(18, 1, StoryScene.waves, 'Coffee tastes better up here'),
      ],
      'c2': [s(65, 2, StoryScene.orbit, 'Late night with the telescope')],
      'c3': [s(180, 3, StoryScene.confetti, 'The studio is officially open')],
      'c4': [s(300, 4, StoryScene.dunes, 'Long road, good playlist')],
      'c5': [s(540, 5, StoryScene.waves, 'Sea was freezing. Worth it.')],
    };
  }

  // Keyed on the account object, which the store replaces on sign out.
  static final Expando<StoryBox> _boxes = Expando();

  static StoryBox of(AppStore store) => _boxes[store.me] ??= StoryBox._(store.clock());

  late final Map<String, List<Story>> seeded;
  final List<Story> mine = [];

  void post(Story story) {
    mine.add(story);
    notifyListeners();
  }

  void remove(Story story) {
    mine.remove(story);
    notifyListeners();
  }

  /// Contacts with stories: unseen first, blocked contacts left out.
  List<StoryReel> reels(AppStore store) {
    final all = [
      for (final e in seeded.entries)
        if (store.contact(e.key) case final c? when !store.blocked.contains(c.id))
          StoryReel(contactId: c.id, name: c.name, stories: e.value),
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
