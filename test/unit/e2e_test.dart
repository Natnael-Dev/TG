// End-to-end journeys through the whole app, with real preferences and a real
// media folder, plus regressions for bugs they uncovered.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tg/app.dart';
import 'package:tg/data/media.dart';
import 'package:tg/data/models.dart';
import 'package:tg/data/store.dart';
import 'package:tg/screens/chat/chat_screen.dart';
import 'package:tg/screens/chat/devices.dart';
import 'package:tg/screens/chat/media_widgets.dart';
import 'package:tg/screens/chat/sim.dart';
import 'package:tg/screens/pickers.dart';
import 'package:tg/screens/settings/passcode.dart';
import 'package:tg/screens/settings/simulator_screen.dart';
import 'package:tg/widgets/format.dart';

import '../golden/support.dart';
import 'chat_sim_test.dart' show FakeDevices, png;

late Directory dir;
late FakeDevices devices;
late SharedPreferences prefs;
late DateTime now;

/// A clock that always moves, so ids stay unique across restarts.
AppStore newStore() => AppStore(
    prefs: prefs, simulate: false, clock: () => now = now.add(const Duration(microseconds: 1)));

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 150));
  }
}

/// Lets real file operations finish.
Future<void> io(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15)));
    await t.pump(const Duration(milliseconds: 50));
  }
  await settle(t);
}

/// Starts the app, or restarts it, from what is saved.
Future<AppStore> launch(WidgetTester t) async {
  t.view.physicalSize = const Size(780, 1688);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  await t.pumpWidget(const SizedBox());
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
  final store = newStore();
  if (!store.signedIn) store.signIn('+1 555 0100');
  await t.pumpWidget(TgApp(store: store));
  await settle(t);
  return store;
}

Future<void> tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await settle(t);
}

Future<void> back(WidgetTester t) async {
  t.state<NavigatorState>(find.byType(Navigator).first).pop();
  await settle(t);
}

Future<void> quiet(WidgetTester t) async {
  await t.pump(const Duration(seconds: 6));
  await settle(t);
}

Finder text(String s) => find.textContaining(s, findRichText: true).last;

Future<void> write(WidgetTester t, String s) async {
  await t.enterText(find.byType(TextField).last, s);
  await t.pump();
  await tap(t, find.byKey(const ValueKey('send')));
}

/// Writes as [who]: 'me' or a contact id.
Future<void> side(WidgetTester t, String who) async {
  await tap(t, find.byTooltip('More options'));
  await tap(t, find.text('Write as…'));
  await tap(t, find.byKey(ValueKey('as-$who')));
}

Future<void> attach(WidgetTester t, String entry, {String? tab}) async {
  await tap(t, find.byTooltip('Attach'));
  if (tab != null) await tap(t, find.text(tab));
  await t.tap(find.text(entry));
  await io(t);
}

Future<void> hold(WidgetTester t, String message) async {
  // A row just outside the screen is built but offstage.
  final any = find.textContaining(message, findRichText: true, skipOffstage: false);
  if (any.evaluate().isEmpty) await tap(t, find.byTooltip('Scroll to bottom'));
  await t.ensureVisible(any.last);
  await settle(t);
  await t.longPress(text(message));
  await settle(t);
}

Future<void> menu(WidgetTester t, String message, String action) async {
  await hold(t, message);
  await tap(t, find.text(action));
}

Future<void> overflow(WidgetTester t, String entry) async {
  await tap(t, find.byTooltip('More options'));
  await tap(t, find.text(entry));
}

Future<void> createPerson(WidgetTester t, String name) async {
  await tap(t, find.byTooltip('New message'));
  await tap(t, find.text('New chat with a new person'));
  await t.enterText(find.byKey(const ValueKey('person-name')), name);
  await tap(t, find.byKey(const ValueKey('photo-field')));
  await io(t);
  await tap(t, find.byTooltip('Create chat'));
}

Picked make(String name, [List<int>? bytes]) {
  final f = File('${dir.path}/$name')..writeAsBytesSync(bytes ?? png);
  return (path: f.path, name: name);
}

void main() {
  final realDevices = ChatDevices.instance;
  final realPicker = pickImagePath;
  String? clipboard;

  setUpAll(loadFonts);
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('tg_e2e');
    await Media.init(Directory('${dir.path}/media'));
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    now = fixedNow;
    ChatDevices.instance = devices = FakeDevices();
    final avatar = make('me.png').path;
    pickImagePath = () async => avatar;
    clipboard = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') clipboard = (call.arguments as Map)['text'] as String;
      if (call.method == 'Clipboard.getData') return {'text': clipboard};
      return null;
    });
  });
  tearDown(() async {
    ChatDevices.instance = realDevices;
    pickImagePath = realPicker;
    await dir.delete(recursive: true);
  });

  testWidgets('journey: new person, both sides, media, past time, actions, restart', (t) async {
    var store = await launch(t);
    await createPerson(t, 'Zed Zulu');
    final id = store.chats.last.id;
    expect(Media.resolve(store.photoOf(id)), isNotNull);

    // Back-date the conversation.
    await overflow(t, 'Simulator');
    await tap(t, find.text('Set time for new messages'));
    await tap(t, find.descendant(of: find.byType(DatePickerDialog), matching: find.text('10')).first);
    await tap(t, find.text('OK'));
    await tap(t, find.text('OK'));

    await write(t, 'hello from me');
    await side(t, store.chat(id)!.contactId!);
    await write(t, 'hello from Zed');
    devices.images = [make('pic.png')];
    await attach(t, 'Photos');
    devices.files = [make('doc.pdf', List.filled(3000, 1))];
    await attach(t, 'Choose a document', tab: 'File');
    await side(t, 'me');
    devices.clip = make('clip.mp4', [1, 2, 3]);
    await attach(t, 'Videos');
    final mic = await t.startGesture(t.getCenter(find.byKey(const ValueKey('mic'))));
    await t.pump(const Duration(milliseconds: 250));
    for (var i = 0; i < 25; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await mic.up();
    await io(t);
    await quiet(t);

    var c = store.chat(id)!;
    expect(c.messages.map((m) => (m.type, m.outgoing)), [
      (MessageType.text, true),
      (MessageType.text, false),
      (MessageType.photo, false),
      (MessageType.file, false),
      (MessageType.video, true),
      (MessageType.voice, true),
    ]);
    expect(c.messages.every((m) => m.time.day == 10), isTrue);
    for (final m in c.messages.skip(2)) {
      expect(Media.resolve(m.media), isNotNull, reason: m.type.name);
    }

    // Reply, edit, react, forward and delete, on both sides' messages.
    await menu(t, 'hello from Zed', 'Reply');
    await write(t, 'a reply');
    await menu(t, 'hello from me', 'Edit');
    await write(t, 'edited mine');
    await menu(t, 'hello from Zed', 'Edit');
    await write(t, 'edited theirs');
    await hold(t, 'edited theirs');
    await tap(t, find.text('👍').last);
    await menu(t, 'edited mine', 'Customize');
    await tap(t, find.byKey(const ValueKey('add-reaction-🔥')));
    await tap(t, find.byTooltip('Save message'));
    await quiet(t);
    await menu(t, 'edited theirs', 'Forward');
    await tap(t, find.text('Saved Messages'));
    await quiet(t);
    await menu(t, 'a reply', 'Delete');
    await tap(t, find.text('Delete'));
    await write(t, 'bye');

    // Presence, set from the profile.
    await tap(t, find.byKey(const ValueKey('chat-header')));
    await tap(t, find.byTooltip('Edit contact'));
    await tap(t, find.text('Within a week'));
    await tap(t, find.byTooltip('Save'));
    expect(find.text('last seen within a week'), findsWidgets);
    await back(t);
    await t.enterText(find.byType(TextField).last, 'unsent draft');
    await back(t);

    // Without delivery timers messages stay "sending" until a restart.
    final before = store.exportJson().replaceAll('"status":"sending"', '"status":"sent"');
    store = await launch(t);
    expect(store.exportJson(), before);
    c = store.chat(id)!;
    expect(c.draft, 'unsent draft');
    expect(c.messages.map((m) => m.text).where((s) => s.startsWith('edited')),
        ['edited mine', 'edited theirs']);
    expect(c.messages[1].reactions, {'👍': 1});
    expect(c.messages[0].reactions, {'🔥': 1});
    expect(c.messages.any((m) => m.text == 'a reply'), isFalse);
    expect(store.chat('saved')!.last!.forwardedFrom, 'Zed Zulu');
    expect(store.contact(c.contactId)!.presence, Presence.withinWeek);

    // Everything still shows and plays after the restart.
    await tap(t, find.text('Zed Zulu'));
    expect(find.text('last seen within a week'), findsOneWidget);
    expect(find.byType(MissingMedia), findsNothing);
    final voice = c.messages.firstWhere((m) => m.type == MessageType.voice);
    await tap(t, find.byKey(ValueKey('play-${voice.id}')));
    expect(devices.players.single.log, ['play']);
    final video = c.messages.firstWhere((m) => m.type == MessageType.video);
    await t.scrollUntilVisible(find.byKey(ValueKey('media-${video.id}')), 100,
        scrollable: find.byType(Scrollable).first);
    await tap(t, find.byKey(ValueKey('media-${video.id}')));
    expect(devices.videos.single.playing, isTrue);
    await back(t);
    expect(devices.videos.single.disposed, isTrue);

    // Playback of the whole conversation changes nothing.
    await overflow(t, 'Simulator');
    await tap(t, find.text('4x'));
    await tap(t, find.text('Play conversation', skipOffstage: false));
    for (var i = 0; i < 200; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byTooltip('Stop playback'), findsNothing);
    expect(store.exportJson(), before);
    expect(t.takeException(), isNull);
  });

  testWidgets('journey: group with participants survives a restart', (t) async {
    var store = await launch(t);
    await tap(t, find.byTooltip('New message'));
    await tap(t, find.text('New Group'));
    await tap(t, find.text('Alice Morgan'));
    await tap(t, find.text('Ben Carter').last);
    await tap(t, find.byTooltip('Next'));
    await t.enterText(find.byKey(const ValueKey('group-name')), 'Climbers');
    await tap(t, find.byTooltip('Create group'));
    final id = store.chats.last.id;
    await write(t, 'welcome');
    await side(t, 'c2');
    await write(t, 'ben here');
    await quiet(t);

    store = await launch(t);
    final g = store.chat(id)!;
    expect(g.memberIds, ['c1', 'c2']);
    expect((g.memberCount, g.asSenderId), (3, 'c2'));
    expect((g.last!.senderId, g.last!.senderName), ('c2', 'Ben Carter'));
    await tap(t, find.text('Climbers'));
    expect(find.byType(SimBar), findsNothing);
    expect(text('ben here'), findsOneWidget);
  });

  testWidgets('deleting a contact that is referenced everywhere', (t) async {
    var store = await launch(t);
    store.chat('g1')!.asSenderId = 'c2';
    store.saveChat(store.chat('g1')!);
    store.send('saved', 'from Ben', forwardedFrom: 'Ben Carter');
    final count = store.chat('g1')!.memberCount;
    await tap(t, find.byKey(const ValueKey('tab-Contacts')));
    await t.longPress(find.text('Ben Carter'));
    await settle(t);
    await tap(t, find.text('Delete contact'));
    await tap(t, find.text('Delete'));

    final g = store.chat('g1')!;
    // Membership is gone, so the group is one member smaller.
    expect(g.memberIds, ['c3', 'c4']);
    expect((g.memberCount, g.asSenderId), (count - 1, null));
    expect(store.calls.where((c) => c.contactId == 'c2'), isEmpty);
    for (final tab in ['Chats', 'Profile', 'Settings', 'Chats']) {
      await tap(t, find.byKey(ValueKey('tab-$tab')));
    }
    expect(find.byKey(const Key('story-c2')), findsNothing);
    await tap(t, find.text('Weekend Hikers'));
    await tap(t, find.byKey(const ValueKey('chat-header')));
    // A deleted person is not listed as a member again because they once wrote.
    expect(find.text('Ben Carter'), findsNothing);
    await back(t);
    await back(t);
    await tap(t, find.text('Saved Messages'));
    expect(text('Forwarded from'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('every main screen works after the sample data is removed', (t) async {
    var store = await launch(t);
    await tap(t, find.byKey(const ValueKey('tab-Settings')));
    await t.scrollUntilVisible(find.text('Simulator'), 200, scrollable: find.byType(Scrollable).last);
    await tap(t, find.text('Simulator'));
    await t.scrollUntilVisible(find.text('Remove sample data'), 200,
        scrollable: find.byType(Scrollable).last);
    await tap(t, find.text('Remove sample data'));
    await tap(t, find.text('Remove'));
    await quiet(t);

    store = await launch(t);
    expect((store.contacts.length, store.calls.length, store.chats.length), (0, 0, 1));
    for (final tab in ['Contacts', 'Profile', 'Settings', 'Chats']) {
      await tap(t, find.byKey(ValueKey('tab-$tab')));
    }
    await tap(t, find.byKey(const ValueKey('search-field')));
    await back(t);
    await tap(t, find.byTooltip('New message'));
    await back(t);
    await tap(t, find.byTooltip('Open menu'));
    await tap(t, find.text('Saved Messages').last);
    await write(t, 'note');
    await quiet(t);
    await tap(t, find.byKey(const ValueKey('chat-header')));
    await back(t);
    await tap(t, find.byTooltip('Attach'));
    await tap(t, find.text('Contact'));
    await back(t);
    await back(t);
    await tap(t, find.byKey(const Key('story-mine')));
    await tap(t, find.byKey(const Key('story-author')));
    expect(find.text('You (you)'), findsOneWidget);
    await back(t);
    await back(t);

    await tap(t, find.byKey(const ValueKey('tab-Settings')));
    for (final title in [
      'Saved Messages',
      'Recent Calls',
      'Devices',
      'Chat Folders',
      'Notifications and Sounds',
      'Privacy and Security',
      'Data and Storage',
      'Chat Settings',
    ]) {
      await t.scrollUntilVisible(find.text(title), 100, scrollable: find.byType(Scrollable).last);
      await tap(t, find.text(title));
      await back(t);
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('backup goes out and comes back through the Simulator screen', (t) async {
    var store = await launch(t);
    store.setBlocked('c3', true);
    store.send('h1', 'still sending'); // no delivery timers in this store
    await t.pumpWidget(TgApp(store: store));
    await tap(t, find.byKey(const Key('story-c1')));
    await tap(t, find.byKey(const Key('story-like')));
    await tap(t, find.byKey(const Key('story-close')));

    Future<void> entry(String title) async {
      final row = find.text(title);
      await t.scrollUntilVisible(row, 200, scrollable: find.byType(Scrollable).last);
      await tap(t, row);
    }

    await tap(t, find.byKey(const ValueKey('tab-Settings')));
    await entry('Simulator');
    await entry('Export backup');
    final backup = clipboard!;
    await quiet(t);
    await entry('Remove sample data');
    await tap(t, find.text('Remove'));
    await quiet(t);
    store.toggles.clear();
    await entry('Import backup');
    await tap(t, find.text('Paste from clipboard'));
    await tap(t, find.text('Replace'));
    await quiet(t);
    store = await launch(t);
    expect(store.blocked, {'c3'});
    expect(store.chat('h1')!.last!.status, MessageStatus.sent);
    expect(store.toggles.keys.where((k) => k.startsWith('like:')), hasLength(1));

    // A block left over from before the import does not point at nobody.
    store.blocked.add('ghost');
    expect(importBackup(store, jsonEncode(jsonDecode(backup)..remove('blocked'))), isTrue);
    expect(store.blocked, {'c3'});
  });

  testWidgets('a story like survives a restart', (t) async {
    await launch(t);
    await tap(t, find.byKey(const Key('story-c1')));
    await tap(t, find.byKey(const Key('story-like')));
    expect(find.byTooltip('Remove like'), findsOneWidget);
    await tap(t, find.byKey(const Key('story-close')));
    await launch(t);
    await tap(t, find.byKey(const Key('story-c1')));
    expect(find.byTooltip('Remove like'), findsOneWidget);
    await tap(t, find.byKey(const Key('story-close')));
  });

  testWidgets('a picker that returns under the passcode lock does not close it', (t) async {
    var store = await launch(t);
    store.setToggle('passcode=1234', true);
    store = await launch(t);
    Future<void> unlock() async {
      for (final d in ['1', '2', '3', '4']) {
        await tap(t, find.widgetWithText(TextButton, d));
      }
    }

    await unlock();
    await tap(t, find.text('Alice Morgan'));
    final sent = store.chat('h1')!.messages.length;
    devices.images = [make('pic.png')];
    await tap(t, find.byTooltip('Attach'));
    await t.tap(find.text('Photos'));
    // The system picker covers the app before it answers.
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    await io(t);
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    await settle(t);
    expect(find.byType(PasscodeLockScreen), findsOneWidget);
    await unlock();
    expect(find.byType(PasscodeLockScreen), findsNothing);
    expect(store.chat('h1')!.messages.length, sent + 1);
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(find.text('Choose a document'), findsNothing);
    expect(find.text('Gallery'), findsNothing);
  });

  testWidgets('a photo picked while Android restarted the app is recovered', (t) async {
    var store = await launch(t);
    await tap(t, find.text('Alice Morgan'));
    await tap(t, find.byTooltip('Attach'));
    devices.hang = true;
    await t.tap(find.text('Camera'));
    await t.pump();
    // The process dies here; only what was saved is left.
    devices.lost = [make('shot.png')];
    store = await launch(t);
    await io(t);
    final m = store.chat('h1')!.last!;
    expect((m.type, m.outgoing), (MessageType.photo, true));
    expect(Media.resolve(m.media), isNotNull);
    expect(store.toggles.keys.where((k) => k.startsWith('pendingPick:')), isEmpty);
  });

  testWidgets('a new contact can be messaged from New Message', (t) async {
    final store = await launch(t);
    final person = store.addContact('Gina', '+1 555 0199');
    await tap(t, find.byTooltip('New message'));
    await tap(t, find.text('Gina'));
    expect(t.takeException(), isNull);
    expect(t.widget<ChatScreen>(find.byType(ChatScreen)).chatId,
        store.chats.singleWhere((c) => c.contactId == person.id).id);
  });

  testWidgets('a renamed duplicate chat keeps its name when the contact is edited', (t) async {
    final store = await launch(t);
    final copy = store.duplicateChat('h1')..title = 'Alice, other timeline';
    store.saveChat(copy);
    await tap(t, find.text('Alice Morgan').first);
    await tap(t, find.byKey(const ValueKey('chat-header')));
    await tap(t, find.byTooltip('Edit contact'));
    await t.enterText(find.byType(TextFormField).first, 'Alicia');
    await tap(t, find.byTooltip('Save'));
    expect(store.chat('h1')!.title, 'Alicia');
    expect(store.chat(copy.id)!.title, 'Alice, other timeline');
  });

  testWidgets('search survives an emoji just before the match', (t) async {
    final store = await launch(t);
    store.send('h2', '${'😀' * 20}xx needle'); // odd offset: mid-emoji
    await tap(t, find.byKey(const ValueKey('search-field')));
    await t.enterText(find.byType(TextField).last, 'needle');
    await settle(t);
    expect(t.takeException(), isNull);
    expect(text('needle'), findsWidgets);
  });

  test('a date in the future is not shown as a weekday of this week', () {
    expect(listTime(DateTime(2027, 3, 1), fixedNow), '01.03.27');
    expect(listTime(DateTime(2026, 6, 18), fixedNow), 'Jun 18');
    expect(listTime(DateTime(2026, 6, 12), fixedNow), 'Fri');
  });

  testWidgets('a missing shared photo is not replaced by made-up art, and photos decode small',
      (t) async {
    final store = await launch(t);
    store.send('h2', '', type: MessageType.photo, media: 'gone.png', seed: 1000);
    await tap(t, find.text('Ben Carter'));
    await tap(t, find.byKey(const ValueKey('chat-header')));
    await t.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await settle(t);
    expect(find.byType(MissingMedia), findsOneWidget);
    await back(t);
    await back(t);

    // A camera photo must not be decoded at full size for a bubble.
    final media = (await t.runAsync(() => Media.import(make('big.png').path)))!;
    store.send('h2', '', type: MessageType.photo, media: media, seed: 1000);
    await settle(t);
    await tap(t, find.text('Ben Carter'));
    final images = t.widgetList<Image>(
        find.descendant(of: find.byType(MessagePhoto), matching: find.byType(Image)));
    expect(images, isNotEmpty);
    expect(images.every((i) => i.image is ResizeImage), isTrue);
  });

  test('unreadable saved data is set aside, not overwritten', () async {
    await prefs.setString('tg.state.v1', '{"contacts": 5');
    final store = newStore()..signIn('+1');
    expect(store.contacts, isNotEmpty);
    expect(prefs.getString('tg.state.v1.unreadable'), '{"contacts": 5');
  });
}
