import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tg/data/store.dart';
import 'package:tg/screens/chat/chat_screen.dart';
import 'package:tg/screens/stories/stories.dart';
import 'package:tg/screens/stories/story_composer.dart';
import 'package:tg/screens/stories/story_viewer.dart';

import 'support.dart';

const _host = Scaffold(body: SafeArea(child: Column(children: [StoriesRow()])));

/// pumpAndSettle would play every story to the end, so step by hand.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Future<AppStore> open(WidgetTester tester, {Brightness brightness = Brightness.light}) async {
  final store = testStore();
  await pumpScreen(tester, _host, store: store, brightness: brightness);
  return store;
}

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await settle(tester);
}

double progress(WidgetTester tester) => tester
    .widget<FractionallySizedBox>(find.byKey(const Key('story-progress')))
    .widthFactor!;

Future<void> tapSide(WidgetTester tester, {required bool left}) async {
  final area = tester.getRect(find.byKey(const Key('story-area')));
  await tester.tapAt(Offset(left ? area.left + 30 : area.right - 30, area.center.dy));
  await settle(tester);
}

Future<void> post(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(const Key('story-text')), text);
  await tester.pump();
  await tester.tap(find.byKey(const Key('story-post')));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadFonts);

  for (final b in Brightness.values) {
    testWidgets('snapshots ${b.name}', (tester) async {
      final store = testStore()..markStorySeen('c3');
      await pumpScreen(tester, _host, store: store, brightness: b);
      await snapshot('stories_row_${b.name}');

      await tapKey(tester, 'story-c1');
      await tester.pump(const Duration(milliseconds: 1000));
      await snapshot('stories_viewer_${b.name}');
      await tapKey(tester, 'story-close');

      await tapKey(tester, 'story-mine');
      await tester.enterText(find.byKey(const Key('story-text')), 'Hello from the demo');
      await tester.pumpAndSettle();
      await snapshot('stories_compose_${b.name}');
      await tester.tap(find.byKey(const Key('story-post')));
      await tester.pumpAndSettle();
      await tapKey(tester, 'story-mine');
      await snapshot('stories_mine_${b.name}');
      await tapKey(tester, 'story-close');
    });
  }

  testWidgets('row is 96px, and viewing marks a contact seen', (tester) async {
    final store = await open(tester);
    expect(tester.getSize(find.byType(StoriesRow)).height, 96);
    expect(store.seenStories, isEmpty);
    await tapKey(tester, 'story-c1');
    expect(store.seenStories, {'c1'});
    await tapKey(tester, 'story-close');
    // Seen contacts move behind unseen ones.
    expect(tester.getTopLeft(find.byKey(const Key('story-c2'))).dx,
        lessThan(tester.getTopLeft(find.text('Alice')).dx));
  });

  testWidgets('auto-advances through people and closes at the end', (tester) async {
    final store = await open(tester);
    await tapKey(tester, 'story-c4');
    expect(find.text('Long road, good playlist'), findsOneWidget);
    await tester.pump(storyDuration);
    await settle(tester);
    expect(find.text('Sea was freezing. Worth it.'), findsOneWidget);
    expect(store.seenStories, {'c4', 'c5'});
    await tester.pump(storyDuration);
    await tester.pumpAndSettle();
    expect(find.byType(StoryViewer), findsNothing);
  });

  testWidgets('tapping sides steps back and forth', (tester) async {
    await open(tester);
    await tapKey(tester, 'story-c1');
    await tapSide(tester, left: false);
    expect(find.text('Coffee tastes better up here'), findsOneWidget);
    await tapSide(tester, left: true);
    expect(find.text('Made it to the ridge before sunrise'), findsOneWidget);
    await tapSide(tester, left: false);
    await tapSide(tester, left: false);
    expect(find.text('Late night with the telescope'), findsOneWidget);
    await tapKey(tester, 'story-close');
  });

  testWidgets('holding pauses without changing story', (tester) async {
    await open(tester);
    await tapKey(tester, 'story-c1');
    final gesture =
        await tester.startGesture(tester.getCenter(find.byKey(const Key('story-area'))));
    await tester.pump(const Duration(milliseconds: 600));
    final held = progress(tester);
    await tester.pump(const Duration(seconds: 10));
    expect(progress(tester), held);
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(progress(tester), greaterThan(held));
    expect(find.text('Made it to the ridge before sunrise'), findsOneWidget);
    await tapKey(tester, 'story-close');
  });

  testWidgets('swipe down closes, a short drag does not', (tester) async {
    await open(tester);
    await tapKey(tester, 'story-c1');
    final area = find.byKey(const Key('story-area'));
    await tester.timedDrag(area, const Offset(0, 60), const Duration(milliseconds: 500));
    await settle(tester);
    expect(find.byType(StoryViewer), findsOneWidget);
    await tester.timedDrag(area, const Offset(0, 250), const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.byType(StoryViewer), findsNothing);
  });

  testWidgets('like toggles', (tester) async {
    await open(tester);
    await tapKey(tester, 'story-c1');
    await tapKey(tester, 'story-like');
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    await tapKey(tester, 'story-like');
    expect(find.byIcon(Icons.favorite), findsNothing);
    await tapKey(tester, 'story-close');
  });

  testWidgets('reply pauses, sends to the chat and opens it', (tester) async {
    final store = await open(tester);
    await tapKey(tester, 'story-c2');
    await tapKey(tester, 'story-reply');
    final paused = progress(tester);
    await tester.pump(const Duration(seconds: 10));
    expect(progress(tester), paused);
    await tester.enterText(find.byKey(const Key('story-reply')), 'Great shot');
    await tester.pump();
    await tester.tap(find.byKey(const Key('story-send')));
    await tester.pumpAndSettle();
    expect(store.chat('h2')!.last!.text, 'Great shot');
    expect(tester.widget<ChatScreen>(find.byType(ChatScreen)).chatId, 'h2');
    expect(find.byType(StoryViewer), findsNothing);
  });

  testWidgets('my story is posted as text, viewed and deleted', (tester) async {
    await open(tester);
    await tapKey(tester, 'story-mine');
    expect(find.textContaining('no camera'), findsOneWidget);
    await post(tester, 'First one');
    await tapKey(tester, 'story-mine');
    expect(find.text('First one'), findsOneWidget);
    expect(find.byKey(const Key('story-reply')), findsNothing);
    await tester.tap(find.byKey(const Key('story-delete')));
    await tester.pumpAndSettle();
    await tapKey(tester, 'story-mine');
    expect(find.byType(StoryComposer), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
  });

  testWidgets('blocked contacts are hidden and sign out drops my stories', (tester) async {
    final store = await open(tester);
    store.setBlocked('c1', true);
    await tester.pump();
    expect(find.byKey(const Key('story-c1')), findsNothing);
    await tapKey(tester, 'story-add');
    await post(tester, 'Temporary');
    store.signOut();
    await tester.pump();
    await tapKey(tester, 'story-mine');
    expect(find.byType(StoryComposer), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
  });
}
