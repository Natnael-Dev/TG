// Regression tests for defects found in review.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tg/app.dart';
import 'package:tg/data/models.dart';
import 'package:tg/data/store.dart';
import 'package:tg/screens/auth/auth_flow.dart';
import 'package:tg/screens/chat/chat_screen.dart';
import 'package:tg/screens/home/home_screen.dart';
import 'package:tg/screens/settings/chat_settings_screen.dart';
import 'package:tg/screens/settings/passcode.dart';
import 'package:tg/screens/stories/stories.dart';
import 'package:tg/screens/stories/story_viewer.dart';
import 'package:tg/theme/tg_theme.dart';
import 'package:tg/widgets/common.dart';

import '../golden/support.dart';

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 3; i++) {
    await t.pump(const Duration(milliseconds: 400));
  }
}

void useScreen(WidgetTester t, Size size) {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Future<void> pumpApp(WidgetTester t, AppStore store) async {
  useScreen(t, const Size(390, 1200));
  await t.pumpWidget(TgApp(store: store));
  await settle(t);
}

Future<void> unlock(WidgetTester t) async {
  for (final d in '1234'.split('')) {
    await t.tap(find.text(d));
  }
  await settle(t);
}

void background(WidgetTester t) {
  for (final state in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    t.binding.handleAppLifecycleStateChanged(state);
  }
}

/// Pumps [home] on a 320x568 phone with 1.5x text; overflows fail the test.
Future<void> pumpSmall(WidgetTester t, Widget home, {AppStore? store}) async {
  useScreen(t, const Size(320, 568));
  await t.pumpWidget(StoreScope(
    store: store ?? testStore(),
    child: MaterialApp(
      theme: tgTheme(Brightness.light),
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.5)), child: child!),
      home: home,
    ),
  ));
  await settle(t);
}

void main() {
  setUpAll(loadFonts);

  testWidgets('nothing is built behind the launch passcode screen', (t) async {
    await pumpApp(t, testStore()..toggles['passcode=1234'] = true);
    expect(find.byType(PasscodeLockScreen), findsOneWidget);
    expect(find.byType(HomeScreen, skipOffstage: false), findsNothing);
    await unlock(t);
    expect(find.byType(PasscodeLockScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('a story ending on resume does not close the passcode lock', (t) async {
    await pumpApp(t, testStore()..toggles['passcode=1234'] = true);
    await unlock(t);
    final last = find.byKey(const Key('story-c5')); // The last reel.
    await t.scrollUntilVisible(last, 100,
        scrollable: find.descendant(of: find.byType(StoriesRow), matching: find.byType(Scrollable)));
    await t.ensureVisible(last);
    await t.pump();
    await t.tap(last);
    await t.pump();
    await t.pump(const Duration(milliseconds: 4400));
    expect(find.byType(StoryViewer), findsOneWidget);
    background(t);
    for (var i = 0; i < 40; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(PasscodeLockScreen), findsOneWidget);
  });

  testWidgets('a typed draft does not survive log out', (t) async {
    final store = testStore();
    await pumpApp(t, store);
    await t.tap(find.text('Ben Carter').first);
    await settle(t);
    await t.enterText(find.byType(TextField), 'secret draft');
    store.signOut();
    await settle(t);
    expect(find.byType(AuthFlow), findsOneWidget);
    expect(store.chat('h2')!.draft, isEmpty);
  });

  testWidgets('deleting a chat with the emoji panel open leaves it', (t) async {
    final store = testStore();
    await pumpApp(t, store);
    await t.tap(find.text('Ben Carter').first);
    await settle(t);
    await t.tap(find.byTooltip('Emoji'));
    await settle(t);
    await t.tap(find.byTooltip('More options'));
    await settle(t);
    await t.tap(find.text('Delete chat'));
    await settle(t);
    await t.tap(find.text('Delete'));
    await settle(t);
    expect(store.chat('h2'), isNull);
    expect(find.byType(ChatScreen), findsNothing);
  });

  test('a message still sending at shutdown is not stuck after restart', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    AppStore(prefs: prefs, clock: () => fixedNow, simulate: false).send('h1', 'pending');
    final restored = AppStore(prefs: prefs, clock: () => fixedNow, simulate: false);
    expect(restored.chat('h1')!.messages.last.status, MessageStatus.sent);
  });

  testWidgets('no reply arrives after the peer is blocked or the chat deleted', (t) async {
    final store = AppStore(clock: () => fixedNow);
    addTearDown(store.dispose);
    // Automatic replies are opt-in per chat.
    store.chat('h2')!.autoReply = true;
    store.chat('h3')!.autoReply = true;
    store.send('h2', 'one');
    final deleted = store.chat('h3')!;
    store.send('h3', 'two');
    await t.pump(const Duration(milliseconds: 1000));
    expect(store.typing, {'h2', 'h3'});
    store.setBlocked('c2', true);
    expect(store.typing, {'h3'});
    store.deleteChat('h3');
    final counts = (store.chat('h2')!.messages.length, deleted.messages.length);
    await t.pump(const Duration(seconds: 3));
    expect((store.chat('h2')!.messages.length, deleted.messages.length), counts);
    expect(store.typing, isEmpty);
  });

  testWidgets('the badge counter setting hides the tab badge', (t) async {
    await pumpScreen(t, const HomeScreen(), store: testStore()..toggles['notify.badge'] = false);
    expect(find.byKey(const ValueKey('tab-badge')), findsNothing);
  });

  testWidgets('login code boxes fit a narrow phone', (t) async {
    await pumpSmall(t, const CodeScreen(phone: '+1 5550100'));
  });

  testWidgets('background swatches wrap with large text', (t) async {
    await pumpSmall(t, const ChatSettingsScreen());
  });

  testWidgets('empty states scroll when space is short', (t) async {
    await pumpSmall(
        t,
        const Scaffold(
            body: Column(children: [
          SizedBox(height: 480),
          Expanded(child: EmptyState(icon: Icons.call, title: 'No calls yet', message: 'Nothing here.')),
        ])));
  });

  testWidgets('pinned message bar grows with large text', (t) async {
    final store = testStore();
    store.togglePinMessage('g1', store.chat('g1')!.messages.last.id);
    await pumpSmall(t, const ChatScreen(chatId: 'g1'), store: store);
    expect(find.byKey(const ValueKey('pinned-bar')), findsOneWidget);
  });

  testWidgets('message menu fits a narrow phone', (t) async {
    await pumpSmall(t, const ChatScreen(chatId: 'h1'));
    await t.longPress(find.textContaining('Call me when', findRichText: true));
    await settle(t);
    expect(find.byTooltip('More reactions'), findsOneWidget);
  });

  testWidgets('emoji panel fits a landscape phone', (t) async {
    useScreen(t, const Size(568, 320));
    await t.pumpWidget(StoreScope(
        store: testStore(),
        child: MaterialApp(theme: tgTheme(Brightness.light), home: const ChatScreen(chatId: 'h1'))));
    await settle(t);
    await t.tap(find.byTooltip('Emoji'));
    await settle(t);
  });
}
