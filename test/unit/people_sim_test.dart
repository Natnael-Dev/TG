import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tg/data/media.dart';
import 'package:tg/data/models.dart';
import 'package:tg/data/store.dart';
import 'package:tg/screens/calls/call_screen.dart';
import 'package:tg/screens/calls/calls_screen.dart';
import 'package:tg/screens/chat/chat_screen.dart';
import 'package:tg/screens/compose/new_message_screen.dart';
import 'package:tg/screens/contacts/add_contact_screen.dart';
import 'package:tg/screens/contacts/contacts_screen.dart';
import 'package:tg/screens/home/chat_cell.dart';
import 'package:tg/screens/home/home_screen.dart';
import 'package:tg/screens/pickers.dart';
import 'package:tg/screens/profile/chat_info_screen.dart';
import 'package:tg/screens/profile/edit_chat_screen.dart';
import 'package:tg/screens/profile/my_profile_screen.dart';
import 'package:tg/screens/profile/quick_edit.dart';
import 'package:tg/screens/settings/settings_screen.dart';
import 'package:tg/screens/settings/simulator_screen.dart';
import 'package:tg/screens/stories/stories.dart';
import 'package:tg/screens/stories/story_data.dart';
import 'package:tg/widgets/format.dart';

import '../golden/support.dart';

/// A 1x1 PNG.
const _png = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

Future<void> settle(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(milliseconds: 600));
  await t.pump(const Duration(milliseconds: 600));
}

Future<void> tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await settle(t);
}

/// Lets real file copies started by a tap finish.
Future<void> io(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump();
  }
  await settle(t);
}

/// Opens [screen] over a blank root, so that saving has somewhere to pop to.
Future<void> show(WidgetTester t, Widget screen, {AppStore? store}) async {
  await t.pumpWidget(const SizedBox());
  await pumpScreen(t, const Scaffold(), store: store);
  t.state<NavigatorState>(find.byType(Navigator)).push(MaterialPageRoute<void>(builder: (_) => screen));
  await settle(t);
}

/// Waits for a snack bar to leave; it can cover what is tapped next.
Future<void> clearToast(WidgetTester t) async {
  await t.pump(const Duration(seconds: 6));
  await settle(t);
}

Finder day(String d) => find.descendant(of: find.byType(DatePickerDialog), matching: find.text(d)).first;

Finder row(String text) => find.text(text).last;

void main() {
  late Directory dir;
  late String source;
  final realPicker = pickImagePath;

  setUpAll(loadFonts);
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('tg_sim');
    await Media.init(Directory('${dir.path}/media'));
    source = '${dir.path}/pick.png';
    await File(source).writeAsBytes(base64Decode(_png));
    pickImagePath = () async => source;
  });
  tearDown(() async {
    pickImagePath = realPicker;
    await dir.delete(recursive: true);
  });

  testWidgets('contact editor changes everything about a person', (t) async {
    final store = testStore();
    await show(t, const EditProfileScreen(contactId: 'c2'), store: store);
    await tap(t, find.byKey(const ValueKey('photo-field')));
    await io(t);
    final fields = find.byType(TextFormField);
    await t.enterText(fields.at(0), 'Benjamin Franklin');
    await t.enterText(fields.at(1), 'benfranklin');
    await t.enterText(fields.at(2), 'Printer');
    await t.enterText(fields.at(3), '+44 1234');
    await tap(t, row('Within a month'));
    await tap(t, find.text('Premium'));
    await tap(t, find.text('Verified'));
    await tap(t, find.byTooltip('Save'));

    final c = store.contact('c2')!;
    expect((c.name, c.username, c.bio, c.phone), ('Benjamin Franklin', 'benfranklin', 'Printer', '+44 1234'));
    expect(c.presence, Presence.withinMonth);
    expect(c.premium, isTrue);
    expect(Media.resolve(c.photo), isNotNull);
    expect(store.chat('h2')!.title, 'Benjamin Franklin');
    expect(store.chat('h2')!.verified, isTrue);
  });

  testWidgets('a taken username is refused and the photo can be removed', (t) async {
    final store = testStore()..contact('c2')!.photo = 'gone.png';
    await show(t, const EditProfileScreen(contactId: 'c2'), store: store);
    await t.enterText(find.byType(TextFormField).at(1), 'alicem');
    await tap(t, find.byTooltip('Save'));
    expect(find.text('This username is already taken'), findsOneWidget);
    await t.enterText(find.byType(TextFormField).at(1), 'bencarter');
    await tap(t, find.byKey(const ValueKey('photo-field')));
    await tap(t, find.text('Remove photo'));
    await tap(t, find.byTooltip('Save'));
    expect(store.contact('c2')!.photo, isNull);
  });

  testWidgets('exact last seen is picked by date and time and shown', (t) async {
    final store = testStore();
    await show(t, const EditProfileScreen(contactId: 'c1'), store: store);
    await tap(t, row('Last seen at exact time'));
    await tap(t, day('10'));
    await tap(t, find.text('OK'));
    await tap(t, find.text('OK'));
    expect(find.text('Jun 10, 2026 at 14:30'), findsOneWidget);
    await tap(t, find.byTooltip('Save'));
    final c = store.contact('c1')!;
    expect((c.presence, c.lastSeen), (Presence.lastSeen, DateTime(2026, 6, 10, 14, 30)));

    final text = presenceText(c, store.clock());
    await show(t, const ContactsScreen(), store: store);
    expect(find.text(text), findsOneWidget);
    await show(t, const ChatInfoScreen(chatId: 'h1'), store: store);
    expect(find.text(text), findsOneWidget);
  });

  testWidgets('my profile: photo, status and premium', (t) async {
    final store = testStore();
    await show(t, const MyProfileScreen(), store: store);
    // In the header and on the status row.
    expect(find.text('online'), findsNWidgets(2));
    await tap(t, find.text('Set Profile Photo'));
    await io(t);
    expect(Media.resolve(store.me.photo), isNotNull);
    await tap(t, find.text('Remove Profile Photo'));
    expect(store.me.photo, isNull);
    await tap(t, find.byTooltip('Edit profile'));
    await tap(t, row('Within a week'));
    await tap(t, find.text('Premium'));
    await tap(t, find.byTooltip('Save'));
    expect(find.text('last seen within a week'), findsNWidgets(2));
    expect(store.me.premium, isTrue);
    expect(store.contacts.length, 6);
  });

  testWidgets('new chat with a new person, from compose', (t) async {
    final store = testStore();
    await show(t, const NewMessageScreen(), store: store);
    await tap(t, find.text('New chat with a new person'));
    await tap(t, find.byTooltip('Create chat'));
    expect(find.text('Enter your name'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('person-name')), 'Zed Zulu');
    await tap(t, find.byKey(const ValueKey('photo-field')));
    await io(t);
    await tap(t, find.byTooltip('Create chat'));
    final chat = store.chats.last;
    expect(chat.title, 'Zed Zulu');
    expect(store.photoOf(chat.id), isNotNull);
    expect(t.widget<ChatScreen>(find.byType(ChatScreen)).chatId, chat.id);
  });

  testWidgets('drawer offers a new chat', (t) async {
    await show(t, const HomeScreen());
    await tap(t, find.byTooltip('Open menu'));
    await tap(t, find.text('New Chat'));
    expect(find.byKey(const ValueKey('person-name')), findsOneWidget);
  });

  testWidgets('new group keeps its members and photo', (t) async {
    final store = testStore();
    await show(t, const NewGroupScreen(), store: store);
    await tap(t, find.text('Alice Morgan'));
    await tap(t, find.byTooltip('Next'));
    await tap(t, find.byKey(const ValueKey('photo-field')));
    await io(t);
    await t.enterText(find.byKey(const ValueKey('group-name')), 'Climbers');
    await tap(t, find.byTooltip('Create group'));
    final g = store.chats.last;
    expect(g.memberIds, ['c1']);
    expect(Media.resolve(g.photo), isNotNull);
  });

  testWidgets('contacts: add with photo, edit, delete', (t) async {
    final store = testStore();
    await show(t, const AddContactScreen(), store: store);
    await t.enterText(find.byKey(const ValueKey('first-name')), 'Gina');
    await t.enterText(find.byKey(const ValueKey('phone')), '+1 555 0199');
    await tap(t, find.byKey(const ValueKey('photo-field')));
    await io(t);
    await tap(t, find.byTooltip('Save'));
    expect(Media.resolve(store.contacts.last.photo), isNotNull);

    await show(t, const ContactsScreen(), store: store);
    await t.longPress(find.text('Ben Carter'));
    await settle(t);
    await tap(t, find.text('Edit contact'));
    await t.enterText(find.byType(TextFormField).at(0), 'Benny');
    await tap(t, find.byTooltip('Save'));
    expect(store.contact('c2')!.name, 'Benny');

    await t.longPress(find.text('Benny'));
    await settle(t);
    await tap(t, find.text('Delete contact'));
    await tap(t, find.text('Delete'));
    expect(store.contact('c2'), isNull);
    expect(store.chat('h2'), isNull);
  });

  testWidgets('chat info reaches both editors', (t) async {
    await show(t, const ChatInfoScreen(chatId: 'h1'));
    await tap(t, find.byTooltip('Edit contact'));
    expect(find.byType(EditProfileScreen), findsOneWidget);
    await t.pageBack();
    await settle(t);
    await tap(t, find.byTooltip('Edit chat'));
    expect(find.byType(EditChatScreen), findsOneWidget);
  });

  testWidgets('editing a private chat: title, photo, flags, background', (t) async {
    final store = testStore();
    await show(t, const EditChatScreen(chatId: 'h2'), store: store);
    await t.enterText(find.byKey(const ValueKey('chat-title')), 'Benny');
    await t.enterText(find.byKey(const ValueKey('chat-description')), 'Old friend');
    await tap(t, find.byKey(const ValueKey('photo-field')));
    await io(t);
    for (final label in ['Verified', 'Muted', 'Secret chat', 'Auto-reply']) {
      await tap(t, find.text(label));
    }
    await tap(t, find.byKey(const ValueKey('wallpaper-Mint')));
    await tap(t, find.byTooltip('Save'));
    final c = store.chat('h2')!;
    expect((c.title, c.description, c.verified, c.muted, c.secret, c.autoReply, c.wallpaper),
        ('Benny', 'Old friend', true, true, true, true, 0xFFDFE8DD));
    expect(store.contact('c2')!.name, 'Benny');
    expect(Media.resolve(store.photoOf('h2')), isNotNull);
    expect(store.photoOf('c2'), store.photoOf('h2'));
  });

  testWidgets('group participants and count overrides', (t) async {
    final store = testStore();
    await show(t, const EditChatScreen(chatId: 'g1'), store: store);
    await tap(t, find.byTooltip('Remove Ben Carter'));
    await tap(t, find.text('Add from contacts'));
    await tap(t, find.text('Elena Rossi'));
    await tap(t, find.byTooltip('Done'));
    await tap(t, find.text('Create participant'));
    await t.enterText(find.byKey(const ValueKey('ask-text')), 'Nina');
    await tap(t, find.text('Add'));
    final count = find.byKey(const ValueKey('chat-count'));
    expect(t.widget<TextFormField>(count).controller!.text, '25');
    await t.enterText(count, '1200');
    await t.enterText(find.byKey(const ValueKey('chat-online')), '87');
    await tap(t, find.byKey(const ValueKey('photo-field')));
    await io(t);
    await tap(t, find.byTooltip('Save'));
    final g = store.chat('g1')!;
    final nina = store.contacts.last;
    expect(nina.name, 'Nina');
    expect(g.memberIds, ['c3', 'c4', 'c5', nina.id]);
    expect((g.memberCount, g.onlineCount), (1200, 87));
    expect(g.photo, isNotNull);

    await show(t, const ChatInfoScreen(chatId: 'g1'), store: store);
    expect(find.text('1.2K members, 87 online'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Nina'), 200, scrollable: find.byType(Scrollable).first);

    // The picture can be taken off again.
    await show(t, const EditChatScreen(chatId: 'g1'), store: store);
    await tap(t, find.byKey(const ValueKey('photo-field')));
    await tap(t, find.text('Remove photo'));
    await tap(t, find.byTooltip('Save'));
    expect(g.photo, isNull);
  });

  testWidgets('channel subscribers and admin choice', (t) async {
    final store = testStore();
    await show(t, const EditChatScreen(chatId: 'ch1'), store: store);
    await t.enterText(find.byKey(const ValueKey('chat-count')), '5000000');
    await tap(t, find.text('I am an admin'));
    await tap(t, find.byTooltip('Save'));
    final c = store.chat('ch1')!;
    expect((c.memberCount, c.isAdmin), (5000000, true));
  });

  testWidgets('duplicate and delete from the editor', (t) async {
    final store = testStore();
    await show(t, const EditChatScreen(chatId: 'g1'), store: store);
    await tap(t, find.text('Duplicate chat'));
    expect(store.chats.last.title, 'Weekend Hikers (copy)');
    await clearToast(t);
    await tap(t, find.text('Delete chat'));
    await tap(t, find.text('Delete'));
    expect(store.chat('g1'), isNull);
  });

  testWidgets('chat list long-press: unread count, duplicate, edit', (t) async {
    final store = testStore();
    await show(t, const HomeScreen(), store: store);
    Future<void> act(String action) async {
      final cell = find.widgetWithText(ChatCell, 'Ben Carter').first;
      await t.ensureVisible(cell);
      await settle(t);
      await t.longPress(cell);
      await settle(t);
      await tap(t, find.byTooltip('Chat actions'));
      await tap(t, find.text(action));
    }

    await act('Set unread count');
    await t.enterText(find.byKey(const ValueKey('ask-text')), '42');
    await tap(t, find.text('OK'));
    expect(store.chat('h2')!.unread, 42);
    await act('Duplicate chat');
    expect(store.chats.last.title, 'Ben Carter (copy)');
    await clearToast(t);
    await act('Edit chat');
    expect(find.byType(EditChatScreen), findsOneWidget);
  });

  testWidgets('call log: add, edit, delete', (t) async {
    final store = testStore();
    await show(t, const CallsScreen(), store: store);
    await tap(t, find.byTooltip('Call simulator'));
    await tap(t, find.text('Add call record'));
    await tap(t, find.byTooltip('Save'));
    expect(find.text('Choose a person'), findsWidgets);
    await tap(t, find.text('Person'));
    await tap(t, find.widgetWithText(ListTile, 'Clara Weiss'));
    await tap(t, find.text('Outgoing'));
    await tap(t, find.text('Video call'));
    await tap(t, find.text('Date and time'));
    await tap(t, day('14'));
    await tap(t, find.text('OK'));
    await tap(t, find.text('OK'));
    await t.enterText(find.byKey(const ValueKey('call-minutes')), '3');
    await t.enterText(find.byKey(const ValueKey('call-seconds')), '5');
    await tap(t, find.byTooltip('Save'));
    final r = store.calls.singleWhere((c) => c.contactId == 'c3');
    expect((r.outgoing, r.video, r.missed, r.duration), (true, true, false, 185));
    expect(r.time, DateTime(2026, 6, 14, 14, 30));
    expect(find.textContaining('(3:05)'), findsOneWidget);

    await t.longPress(find.text('Clara Weiss'));
    await settle(t);
    await tap(t, find.text('Edit call'));
    await tap(t, find.text('Missed'));
    await tap(t, find.byTooltip('Save'));
    expect((r.missed, r.duration), (true, 0));

    await t.longPress(find.text('Clara Weiss'));
    await settle(t);
    await tap(t, find.text('Delete call'));
    expect(store.calls, isNot(contains(r)));
  });

  Future<void> simulate(WidgetTester t, AppStore store, String delay) async {
    await show(t, const CallsScreen(), store: store);
    await tap(t, find.byTooltip('Call simulator'));
    await tap(t, find.text('Simulate incoming call'));
    await tap(t, find.text('Person'));
    await tap(t, find.widgetWithText(ListTile, 'Clara Weiss'));
    await tap(t, find.widgetWithText(ChoiceChip, delay));
    await tap(t, find.text('Start call'));
  }

  testWidgets('incoming call, accepted', (t) async {
    final store = testStore();
    await simulate(t, store, 'Now');
    expect(find.text('Incoming call…'), findsOneWidget);
    await tap(t, find.byKey(const ValueKey('call-Accept')));
    await t.pump(const Duration(seconds: 4));
    await tap(t, find.byKey(const ValueKey('call-End')));
    expect(find.byType(CallScreen), findsNothing);
    final r = store.calls.first;
    expect((r.contactId, r.outgoing, r.missed), ('c3', false, false));
    expect(r.duration, greaterThanOrEqualTo(4));
  });

  testWidgets('incoming call after a delay, declined or unanswered', (t) async {
    final store = testStore();
    await simulate(t, store, '5 s');
    expect(find.byType(CallScreen), findsNothing);
    await t.pump(const Duration(seconds: 5));
    await settle(t);
    await tap(t, find.byKey(const ValueKey('call-Decline')));
    expect((store.calls.first.missed, store.calls.first.duration), (true, 0));
    expect(find.byType(CallsScreen), findsOneWidget);

    await simulate(t, store, 'Now');
    await t.pump(CallScreen.unanswered);
    await settle(t);
    expect(find.byType(CallScreen), findsNothing);
    expect(store.calls.length, 5);
    expect(store.calls.first.missed, isTrue);
  });

  testWidgets('stories: post as a contact with a photo, persisted and deletable', (t) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = AppStore(prefs: prefs, clock: () => fixedNow, simulate: false);
    const host = Scaffold(body: SafeArea(child: Column(children: [StoriesRow()])));
    await show(t, host, store: store);
    await tap(t, find.byKey(const Key('story-add')));
    await tap(t, find.byKey(const Key('story-author')));
    await tap(t, find.widgetWithText(ListTile, 'Farid Haddad'));
    await tap(t, find.byKey(const Key('story-photo')));
    await io(t);
    await tap(t, find.byKey(const Key('story-post')));
    expect(find.byKey(const Key('story-c6')), findsOneWidget);
    expect(StoryBox.of(store).mine, isEmpty);

    final restored = AppStore(prefs: prefs, clock: () => fixedNow, simulate: false);
    final reel = StoryBox.of(restored).reels(restored).first;
    expect(reel.contactId, 'c6');
    expect(Media.resolve(reel.stories.single.photo), isNotNull);

    await show(t, host, store: restored);
    await t.tap(find.byKey(const Key('story-c6')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.byKey(const Key('story-delete')));
    await settle(t);
    expect(find.byKey(const Key('story-c6')), findsNothing);
    expect(storyKeys(AppStore(prefs: prefs, simulate: false)), isEmpty);
  });

  testWidgets('a text story of my own survives a restart', (t) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = AppStore(prefs: prefs, simulate: false);
    StoryBox.of(store).post(Story(caption: 'Still here', palette: 1, time: fixedNow));
    expect(StoryBox.of(AppStore(prefs: prefs, simulate: false)).mine.single.caption, 'Still here');
  });

  testWidgets('simulator: export, remove sample data, import', (t) async {
    String? clipboard;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') clipboard = (call.arguments as Map)['text'];
      if (call.method == 'Clipboard.getData') return {'text': clipboard};
      return null;
    });
    final store = testStore();
    StoryBox.of(store).post(Story(caption: 'Kept', palette: 0, time: fixedNow, authorId: 'c2'));
    await show(t, const SettingsScreen(), store: store);
    await t.scrollUntilVisible(find.text('Simulator'), 200, scrollable: find.byType(Scrollable).first);
    await tap(t, find.text('Simulator'));
    expect(find.text('Writing as either side'), findsOneWidget);
    Future<void> press(String text) async {
      await t.scrollUntilVisible(find.text(text), 100, scrollable: find.byType(Scrollable).last);
      await tap(t, find.text(text));
    }

    await press('Export backup');
    expect(clipboard, contains('tg-backup-1'));
    expect(find.textContaining('Attached files are not included'), findsWidgets);

    await press('Remove sample data');
    await tap(t, find.text('Cancel'));
    expect(store.contacts, isNotEmpty);
    await press('Remove sample data');
    await tap(t, find.text('Remove'));
    expect(store.contacts, isEmpty);
    expect(store.calls, isEmpty);
    expect(store.chats.single.kind, ChatKind.saved);
    expect(storyKeys(store), isEmpty);

    await press('Import backup');
    await t.enterText(find.byKey(const ValueKey('import-text')), 'nonsense');
    await tap(t, find.text('Replace'));
    expect(find.text('That is not a backup'), findsOneWidget);
    await press('Import backup');
    await tap(t, find.text('Paste from clipboard'));
    await tap(t, find.text('Replace'));
    expect(store.contacts.length, 6);
    expect(store.chat('h1'), isNotNull);
    expect(StoryBox.of(store).reels(store).first.stories.last.caption, 'Kept');
  });

  Future<void> hold(WidgetTester t, Finder f) async {
    await t.longPress(f);
    await settle(t);
  }

  testWidgets('holding an avatar edits the person with autosave', (t) async {
    final store = testStore();
    await show(t, const HomeScreen(), store: store);
    await hold(t, find.byKey(const ValueKey('avatar-h2')));
    expect(find.text('Edit contact'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('quick-name')), 'Benny');
    await t.pump();
    expect((store.contact('c2')!.name, store.chat('h2')!.title), ('Benny', 'Benny'));

    await t.enterText(find.byKey(const ValueKey('quick-name')), ' ');
    await t.pump();
    expect(find.text('Enter your name'), findsOneWidget);
    expect(store.contact('c2')!.name, 'Benny');

    await t.enterText(find.byKey(const ValueKey('quick-username')), 'alicem');
    await t.pump();
    expect(find.text('This username is already taken'), findsOneWidget);
    expect(store.contact('c2')!.username, 'bencarter');
    await t.enterText(find.byKey(const ValueKey('quick-username')), 'benny_c');
    await t.pump();
    expect(store.contact('c2')!.username, 'benny_c');

    for (final p in Presence.values.where((p) => p != Presence.lastSeen)) {
      await tap(t, find.byKey(ValueKey('status-${p.name}')));
      expect(store.contact('c2')!.presence, p);
    }
    await tap(t, find.byKey(const ValueKey('status-lastSeen')));
    await tap(t, day('10'));
    await tap(t, find.text('OK'));
    await tap(t, find.text('OK'));
    final c = store.contact('c2')!;
    expect((c.presence, c.lastSeen!.day), (Presence.lastSeen, 10));

    await tap(t, find.byKey(const ValueKey('photo-field')));
    await io(t);
    expect(Media.resolve(store.photoOf('h2')), isNotNull);

    await tap(t, find.byKey(const ValueKey('quick-more')));
    expect(find.byType(EditProfileScreen), findsOneWidget);
  });

  testWidgets('quick edit of a group, a channel and myself', (t) async {
    final store = testStore();
    await show(t, const HomeScreen(), store: store);
    await hold(t, find.byKey(const ValueKey('avatar-g1')));
    await t.enterText(find.byKey(const ValueKey('quick-title')), 'Climbers');
    await t.enterText(find.byKey(const ValueKey('quick-count')), '40');
    await t.enterText(find.byKey(const ValueKey('quick-online')), '90');
    await t.pump();
    final g = store.chat('g1')!;
    expect((g.title, g.memberCount, g.onlineCount), ('Climbers', 40, 40));
    await tap(t, find.byKey(const ValueKey('quick-more')));
    expect(find.byType(EditChatScreen), findsOneWidget);

    await show(t, const ChatInfoScreen(chatId: 'ch1'), store: store);
    await tap(t, find.byKey(const ValueKey('profile-avatar')));
    expect(find.byKey(const ValueKey('quick-online')), findsNothing);
    await t.enterText(find.byKey(const ValueKey('quick-count')), '77');
    await t.pump();
    expect(store.chat('ch1')!.memberCount, 77);

    await show(t, const MyProfileScreen(), store: store);
    await tap(t, find.text('Name'));
    await t.enterText(find.byKey(const ValueKey('quick-name')), 'Ada');
    await t.pump();
    expect(store.me.name, 'Ada');
    expect(store.contacts.length, 6);
    await tap(t, find.byKey(const ValueKey('status-recently')));
    expect(myPresenceText(store.me, store.clock()), 'last seen recently');
  });

  testWidgets('profile rows edit bio and phone in place', (t) async {
    final store = testStore();
    await show(t, const MyProfileScreen(), store: store);
    await tap(t, find.text('Bio'));
    await t.enterText(find.byKey(const ValueKey('ask-text')), 'Climber');
    await tap(t, find.text('Save'));
    await tap(t, find.text('Phone'));
    await t.enterText(find.byKey(const ValueKey('ask-text')), '+44 7000');
    await tap(t, find.text('Save'));
    expect((store.me.bio, store.me.phone), ('Climber', '+44 7000'));
  });

  testWidgets('quick edit fits a 320x568 phone with the keyboard open', (t) async {
    final store = testStore();
    for (final id in ['h2', 'g1']) {
      await show(
          t,
          Builder(
              builder: (context) => Scaffold(
                  body: TextButton(onPressed: () => showQuickEdit(context, id), child: const Text('open')))),
          store: store);
      t.view.physicalSize = const Size(640, 1136);
      await settle(t);
      await tap(t, find.text('open'));
      t.view.viewInsets = const FakeViewPadding(bottom: 520);
      addTearDown(t.view.resetViewInsets);
      await settle(t);
      expect(t.takeException(), isNull);
      final last = find.byKey(ValueKey(id == 'h2' ? 'status-longAgo' : 'quick-online'));
      await t.ensureVisible(last);
      await settle(t);
      expect(t.getBottomLeft(last).dy, lessThanOrEqualTo(568 - 260));
      t.view.resetViewInsets();
    }
  });

  testWidgets('leaving an editor with unsaved changes asks first', (t) async {
    final store = testStore();
    for (final editor in const [EditProfileScreen(contactId: 'c2'), EditChatScreen(chatId: 'h2')]) {
      await show(t, editor, store: store);
      await t.enterText(find.byType(TextFormField).first, 'Changed');
      await t.pump();
      await t.binding.handlePopRoute();
      await settle(t);
      expect(find.text('Save changes?'), findsOneWidget);
      await tap(t, find.text('Discard'));
      expect(find.byType(Form), findsNothing);
      expect(store.contact('c2')!.name, 'Ben Carter');
    }
    await show(t, const EditProfileScreen(contactId: 'c2'), store: store);
    await t.enterText(find.byType(TextFormField).first, 'Benny');
    await t.pump();
    await t.pageBack();
    await settle(t);
    await tap(t, find.text('Save'));
    expect(store.contact('c2')!.name, 'Benny');
    // Nothing changed: leaving is immediate.
    await show(t, const EditChatScreen(chatId: 'h2'), store: store);
    await t.pageBack();
    await settle(t);
    expect(find.text('Save changes?'), findsNothing);
    expect(find.byType(EditChatScreen), findsNothing);
  });

  testWidgets('new screens fit a small phone with large text', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    for (final w in const [
      EditProfileScreen(contactId: 'c1'),
      EditChatScreen(chatId: 'g1'),
      SimulatorScreen(),
      CallScreen(contactId: 'c1', incoming: true),
    ]) {
      await show(t, w);
      t.view.physicalSize = const Size(640, 1136);
      await settle(t);
      expect(t.takeException(), isNull, reason: '$w');
      await t.pumpWidget(const SizedBox());
    }
  });
}
