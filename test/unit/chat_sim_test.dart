import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tg/data/media.dart';
import 'package:tg/data/models.dart';
import 'package:tg/data/store.dart';
import 'package:tg/screens/chat/chat_screen.dart';
import 'package:tg/screens/chat/devices.dart';
import 'package:tg/screens/chat/media_widgets.dart';
import 'package:tg/screens/chat/message_editor.dart';
import 'package:tg/screens/chat/painters.dart';
import 'package:tg/screens/chat/message_bubble.dart';
import 'package:tg/screens/chat/sim.dart';
import 'package:tg/screens/chat/photo_viewer.dart';
import 'package:tg/screens/chat/stickers.dart';
import 'package:tg/theme/tg_theme.dart';

import '../golden/support.dart';

class FakeRecorder implements VoiceRecorder {
  bool available = true, cancelled = false, disposed = false;
  String? path;

  @override
  Future<bool> start(String path) async {
    if (!available) return false;
    File((this.path = path)).writeAsBytesSync([1, 2, 3, 4]);
    return true;
  }

  @override
  Future<void> stop() async {}
  @override
  Future<void> cancel() async => cancelled = true;
  @override
  void dispose() => disposed = true;
}

class FakeAudio implements AudioHandle {
  final positions = StreamController<Duration>.broadcast(sync: true);
  final done = StreamController<void>.broadcast(sync: true);
  final log = <String>[];

  @override
  Stream<Duration> get position => positions.stream;
  @override
  Stream<void> get completed => done.stream;
  @override
  Future<void> play(String path, double rate) async => log.add('play');
  @override
  Future<void> pause() async => log.add('pause');
  @override
  Future<void> resume() async => log.add('resume');
  @override
  Future<void> setRate(double rate) async => log.add('rate $rate');
  @override
  void dispose() => log.add('dispose');
}

class FakeVideo extends VideoHandle {
  bool _playing = false, disposed = false;
  Duration _at = Duration.zero;

  @override
  Future<void> initialize() async {}
  @override
  Duration get duration => const Duration(seconds: 12);
  @override
  Duration get position => _at;
  @override
  bool get playing => _playing;
  @override
  double get aspectRatio => 16 / 9;
  @override
  Widget view() => const ColoredBox(color: Colors.blue);
  @override
  Future<void> play() async {
    _playing = true;
    notifyListeners();
  }

  @override
  Future<void> pause() async {
    _playing = false;
    notifyListeners();
  }

  @override
  Future<void> seek(Duration to) async {
    _at = to;
    notifyListeners();
  }

  @override
  void dispose() {
    disposed = true;
    super.dispose();
  }
}

class FakeDevices extends ChatDevices {
  final mic = FakeRecorder();
  final players = <FakeAudio>[];
  final videos = <FakeVideo>[];
  List<Picked> images = [], files = [];
  Picked? photo, clip;
  bool fail = false;

  /// The camera never answers, as when the process dies under it.
  bool hang = false;
  List<Picked> lost = [];

  @override
  Future<List<Picked>> lostPicks() async {
    final l = lost;
    lost = [];
    return l;
  }

  List<Picked> _check(List<Picked> l) => fail ? throw Exception('no access') : l;

  @override
  Future<List<Picked>> pickImages() async => _check(images);
  @override
  Future<Picked?> takePhoto() async =>
      hang ? Completer<Picked?>().future : _check([?photo]).firstOrNull;
  @override
  Future<Picked?> pickVideo({required bool camera}) async => _check([?clip]).firstOrNull;
  @override
  Future<List<Picked>> pickFiles({required bool audio}) async => _check(files);
  @override
  Future<double?> imageAspect(String path) async => 1.5;
  @override
  Future<Duration?> mediaDuration(String path, {required bool video}) async =>
      const Duration(seconds: 12);
  @override
  VoiceRecorder recorder() => mic;
  @override
  AudioHandle audio() {
    final a = FakeAudio();
    players.add(a);
    return a;
  }

  @override
  VideoHandle video(File file) {
    final v = FakeVideo();
    videos.add(v);
    return v;
  }
}

late FakeDevices devices;
late Directory tmp;

/// A one pixel PNG.
final png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');

Picked file(String name, [List<int>? bytes]) {
  final f = File('${tmp.path}/$name')..writeAsBytesSync(bytes ?? List.filled(2048, 1));
  return (path: f.path, name: name);
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Lets real file operations finish.
Future<void> io(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pump(const Duration(milliseconds: 50));
  }
  await settle(tester);
}

Future<void> tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await settle(tester);
}

Future<AppStore> open(WidgetTester tester, String id,
    {AppStore? store, bool controls = false}) async {
  final s = store ?? testStore();
  if (controls) s.setToggle('sim.showControls.$id', true);
  await pumpScreen(tester, ChatScreen(chatId: id), store: s);
  await settle(tester);
  return s;
}

Finder message(String text) => find.textContaining(text, findRichText: true).last;

Future<void> menu(WidgetTester tester, Finder target) async {
  await tester.longPress(target);
  await settle(tester);
}

Future<void> simulator(WidgetTester tester) async {
  await tap(tester, find.byTooltip('More options'));
  await tap(tester, find.text('Simulator'));
}

Future<void> inSheet(WidgetTester tester, Finder f) async {
  if (f.evaluate().isEmpty) {
    await tester.scrollUntilVisible(f, 200,
      scrollable: find.descendant(of: find.byType(BottomSheet), matching: find.byType(Scrollable)).first);
  }
  await tap(tester, f);
}

Future<void> say(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump();
  await tap(tester, find.byKey(const ValueKey('send')));
}

Future<void> record(WidgetTester tester, {bool cancel = false}) async {
  final g = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey('mic'))));
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pump(const Duration(seconds: 2));
  if (cancel) await g.moveBy(const Offset(-150, 0));
  await g.up();
  await settle(tester);
}

Future<void> attach(WidgetTester tester) => tap(tester, find.byTooltip('Attach'));

void main() {
  setUpAll(loadFonts);
  setUp(() async {
    tmp = Directory.systemTemp.createTempSync('chat_sim');
    await Media.init(Directory('${tmp.path}/media'));
    ChatDevices.instance = devices = FakeDevices();
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  testWidgets('either side of a private chat is one tap away, and it persists', (tester) async {
    final s = await open(tester, 'h1', controls: true);
    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel('Send as You'), findsOneWidget);
    expect(find.bySemanticsLabel('Send as Alice'), findsOneWidget);
    semantics.dispose();
    for (final id in ['me', 'c1']) {
      expect(tester.getSize(find.byKey(ValueKey('side-$id'))).height, greaterThanOrEqualTo(40));
    }
    await tap(tester, find.byKey(const ValueKey('side-c1')));
    expect(s.chat('h1')!.asSenderId, 'c1');
    await say(tester, 'from the other side');
    final m = s.chat('h1')!.last!;
    expect((m.outgoing, m.senderId, m.senderName), (false, 'c1', 'Alice Morgan'));
    expect(s.chat('h1')!.unread, 0);
    expect(s.chat('h1')!.draft, '');
    await tap(tester, find.byKey(const ValueKey('side-me')));
    await say(tester, 'and back');
    expect(s.chat('h1')!.last!.outgoing, isTrue);
  });

  testWidgets('any member can speak in a group; channels have no control', (tester) async {
    final s = await open(tester, 'g1', controls: true);
    await tap(tester, find.byKey(const ValueKey('side-c3')));
    await say(tester, 'Clara here');
    expect(s.chat('g1')!.last!.senderId, 'c3');
    expect(find.text('24 members, 3 online'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await open(tester, 'ch1', store: s, controls: true);
    expect(find.byKey(const ValueKey('sim-side')), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await open(tester, 'saved', store: s, controls: true);
    expect(find.byKey(const ValueKey('sim-side')), findsNothing);
  });

  testWidgets('every kind of message comes from the chosen side', (tester) async {
    final s = testStore();
    s.chat('h1')!.asSenderId = 'c1';
    await open(tester, 'h1', store: s);
    Message last() => s.chat('h1')!.last!;
    void fromAlice(MessageType type) {
      expect((last().type, last().senderId, last().outgoing), (type, 'c1', false));
    }

    // Sticker from the emoji panel.
    await tap(tester, find.byTooltip('Emoji'));
    await tap(tester, find.byTooltip('Stickers'));
    await tap(tester, find.byKey(const ValueKey('sticker-2')));
    fromAlice(MessageType.sticker);
    expect((last().seed, last().text), (2, stickers[2].$1));
    expect(find.byType(StickerArt), findsWidgets);
    await tap(tester, find.byTooltip('Keyboard'));

    await record(tester);
    await io(tester);
    fromAlice(MessageType.voice);

    await attach(tester);
    await tap(tester, find.byKey(const ValueKey('gallery-2')));
    await tap(tester, find.byTooltip('Send photos'));
    fromAlice(MessageType.photo);

    await attach(tester);
    await tap(tester, find.text('Poll'));
    await tester.enterText(find.widgetWithText(TextField, 'Ask a question'), 'Snacks?');
    await tester.enterText(find.widgetWithText(TextField, 'Option 1'), 'A');
    await tester.enterText(find.widgetWithText(TextField, 'Option 2'), 'B');
    await tester.pump();
    await tap(tester, find.text('Create poll'));
    fromAlice(MessageType.poll);

    await attach(tester);
    await tap(tester, find.text('Contact'));
    await tap(tester, find.widgetWithText(ListTile, 'Ben Carter'));
    fromAlice(MessageType.contact);

    await attach(tester);
    await tap(tester, find.text('Location'));
    await tester.enterText(find.widgetWithText(TextField, 'Place name (optional)'), 'Old pier');
    await tap(tester, find.text('Send this location'));
    fromAlice(MessageType.location);
    expect(last().text, 'Old pier');

    // A reply.
    await menu(tester, message('Old pier'));
    await tap(tester, find.text('Reply'));
    await say(tester, 'replying as Alice');
    fromAlice(MessageType.text);
    expect(last().replyToId, isNotNull);
  });

  testWidgets('forwards use the target chat side and keep attachments', (tester) async {
    final s = testStore();
    s.chat('h2')!.asSenderId = 'c2';
    File('${tmp.path}/media/a.pdf').writeAsBytesSync([1]);
    s.send('h1', 'doc.pdf', type: MessageType.file, media: 'a.pdf', fileName: 'doc.pdf', fileSize: 1);
    await open(tester, 'h1', store: s);
    await menu(tester, find.text('doc.pdf'));
    await tap(tester, find.text('Forward'));
    await tap(tester, find.text('Ben Carter'));
    final m = s.chat('h2')!.last!;
    expect((m.senderId, m.media, m.fileName, m.fileSize), ('c2', 'a.pdf', 'doc.pdf', 1));
    expect(m.forwardedFrom, s.me.name);
  });

  testWidgets('the simulator row is off until asked for', (tester) async {
    await open(tester, 'h1');
    expect(find.byType(SimBar), findsNothing);
    await simulator(tester);
    await inSheet(tester, find.text('Show simulator controls'));
    await tester.tapAt(const Offset(20, 40));
    await settle(tester);
    expect(find.byKey(const ValueKey('sim-side')), findsOneWidget);
  });

  testWidgets('holding Send, or the menu, chooses who writes', (tester) async {
    final s = await open(tester, 'h1');
    await tester.enterText(find.byType(TextField), 'from Alice');
    await tester.pump();
    await tester.longPress(find.byKey(const ValueKey('send')));
    await settle(tester);
    await tap(tester, find.byKey(const ValueKey('as-c1')));
    expect(find.text('Writing as Alice Morgan'), findsOneWidget);
    // The typed text survives the choice and is sent as the new writer.
    await tap(tester, find.byKey(const ValueKey('send')));
    final m = s.chat('h1')!.last!;
    expect((m.text, m.outgoing, m.senderId), ('from Alice', false, 'c1'));

    await tap(tester, find.byTooltip('More options'));
    await tap(tester, find.text('Write as…'));
    await tap(tester, find.byKey(const ValueKey('as-me')));
    await say(tester, 'mine');
    expect(s.chat('h1')!.last!.outgoing, isTrue);
    expect(find.byType(SimBar), findsNothing);
  });

  testWidgets('a chosen time can be cleared without the row', (tester) async {
    final s = await open(tester, 'h1');
    s.chat('h1')!.timeCursor = DateTime(2026, 6, 10, 9);
    await simulator(tester);
    await inSheet(tester, find.byTooltip('Use current time'));
    expect(s.chat('h1')!.timeCursor, isNull);
  });

  testWidgets('the day floats under the header while scrolling', (tester) async {
    final s = testStore();
    for (var i = 0; i < 60; i++) {
      s.send('h1', 'line $i', time: DateTime(2026, 6, 1, 9, i), status: MessageStatus.read);
    }
    await open(tester, 'h1', store: s);
    expect(find.text('June 1'), findsNothing);
    final g = await tester.startGesture(const Offset(195, 400));
    for (var i = 0; i < 20; i++) {
      await g.moveBy(const Offset(0, 60));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('June 1'), findsOneWidget);
    await g.up();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);
    expect(find.text('June 1'), findsNothing);
  });

  test('recognises lone emoji and links', () {
    for (final (text, n) in [
      ('👋', 1), ('❤️', 1), ('👨‍👩‍👧👍🏽', 2), ('🇩🇪🇪🇹⭐', 3), //
      ('👍👍👍👍', 0), ('ok 👍', 0), ('12', 0), ('©', 0), ('→', 0), ('', 0),
    ]) {
      expect(loneEmoji(text), n, reason: text);
    }
    List<String> links(String text) => [
          for (final span in linkSpans(text, const TextStyle(fontSize: 1)))
            if (span.style != null) (span as TextSpan).text!
        ];
    expect(links('See https://a.org/b?c=1, or flutter.dev.'), ['https://a.org/b?c=1', 'flutter.dev']);
    expect(links('@alice_m likes #hiking'), ['@alice_m', '#hiking']);
    expect(links('mail a@b.com at 7.30 e.g. now'), isEmpty);
    expect(
        linkSpans('x www.a.b y', const TextStyle()).map((s) => (s as TextSpan).text).join(), 'x www.a.b y');
  });

  testWidgets('customize changes an incoming message completely', (tester) async {
    final s = testStore();
    await open(tester, 'h1', store: s);
    final m = s.chat('h1')!.last!;
    await menu(tester, message('Call me when you get'));
    await tap(tester, find.text('Customize'));
    expect(find.byType(MessageEditor), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('edit-text')), 'Rewritten');
    await tap(tester, find.text('Sender'));
    await tap(tester, find.widgetWithText(ListTile, 'You (you)'));
    await tap(tester, find.text('failed'));
    await tap(tester, find.text('Marked as edited'));
    await tester.enterText(find.byKey(const ValueKey('edit-forwarded')), 'Nora');
    await tester.scrollUntilVisible(find.byKey(const ValueKey('add-reaction-🔥')), 200,
        scrollable: find.byType(Scrollable).first);
    await tap(tester, find.byKey(const ValueKey('add-reaction-🔥')));
    await tap(tester, find.byTooltip('More 🔥'));
    await tap(tester, find.text('🔥').first);
    await tester.enterText(find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)), '17');
    await tap(tester, find.text('OK'));
    await tap(tester, find.byTooltip('Save message'));
    expect(m.text, 'Rewritten');
    expect((m.outgoing, m.senderId, m.status), (true, null, MessageStatus.failed));
    expect((m.edited, m.forwardedFrom), (true, 'Nora'));
    expect(m.reactions, {'🔥': 17});
    expect(find.byKey(ValueKey('status-${m.id}-failed')), findsOneWidget);
  });

  testWidgets('editor changes date and time and reorders history', (tester) async {
    final s = await open(tester, 'h1');
    final m = s.chat('h1')!.last!;
    await menu(tester, message('Call me when you get'));
    await tap(tester, find.text('Customize'));
    await tap(tester, find.text('Date and time'));
    await tap(tester, find.descendant(of: find.byType(DatePickerDialog), matching: find.text('10')).first);
    await tap(tester, find.text('OK'));
    await tap(tester, find.text('OK'));
    await tap(tester, find.byTooltip('Save message'));
    expect((m.time.month, m.time.day, m.time.hour, m.time.minute), (6, 10, 14, 28));
    expect(s.chat('h1')!.last, isNot(same(m)));
  });

  testWidgets('editor removes a reply, sets views and voice length', (tester) async {
    final s = testStore();
    final post = s.chat('ch1')!.messages.first;
    s.chat('ch1')!.isAdmin = true;
    final voice = s.send('ch1', '', type: MessageType.voice, duration: 5, replyToId: post.id);
    await pumpScreen(tester, MessageEditor(chatId: 'ch1', messageId: voice.id), store: s);
    await tap(tester, find.byTooltip('Remove reply'));
    await tester.enterText(find.byKey(const ValueKey('edit-views')), '900');
    await tester.enterText(find.byKey(const ValueKey('edit-duration')), '75');
    await tap(tester, find.byTooltip('Save message'));
    expect((voice.replyToId, voice.views, voice.duration), (null, 900, 75));
  });

  testWidgets('reaction, pin and delete work on the other side', (tester) async {
    final s = await open(tester, 'h1');
    final m = s.chat('h1')!.last!;
    await menu(tester, message('Call me when you get'));
    await tap(tester, find.text('🔥'));
    expect(m.myReaction, '🔥');
    await menu(tester, message('Call me when you get'));
    await tap(tester, find.text('Pin'));
    expect(m.pinned, isTrue);
    // By row: the pinned bar now repeats the text.
    await menu(tester, find.byKey(ValueKey('message-${m.id}')));
    await tap(tester, find.text('Delete'));
    await tap(tester, find.widgetWithText(TextButton, 'Delete'));
    expect(s.chat('h1')!.messages, isNot(contains(m)));
  });

  testWidgets('chosen time applies to new messages until reset', (tester) async {
    final s = await open(tester, 'h1', controls: true);
    await simulator(tester);
    await inSheet(tester, find.text('Set time for new messages'));
    await tap(tester, find.descendant(of: find.byType(DatePickerDialog), matching: find.text('10')).first);
    await tap(tester, find.text('OK'));
    await tap(tester, find.text('OK'));
    expect(s.chat('h1')!.timeCursor, DateTime(2026, 6, 10, 14, 30));
    expect(find.text('Jun 10, 14:30'), findsOneWidget);
    await say(tester, 'back then');
    final m = s.chat('h1')!.messages.firstWhere((m) => m.text == 'back then');
    expect(m.time, DateTime(2026, 6, 10, 14, 30));
    expect(s.chat('h1')!.timeCursor, DateTime(2026, 6, 10, 14, 31));
    await tap(tester, find.byKey(const ValueKey('sim-time-reset')));
    expect(s.chat('h1')!.timeCursor, isNull);
    expect(find.byKey(const ValueKey('sim-time')), findsNothing);
  });

  testWidgets('inserts a service message', (tester) async {
    final s = await open(tester, 'h1');
    await simulator(tester);
    await inSheet(tester, find.text('Insert service message'));
    await tap(tester, find.text('Missed call from Alice Morgan'));
    await tap(tester, find.text('Insert'));
    final m = s.chat('h1')!.last!;
    expect((m.type, m.outgoing, m.text), (MessageType.service, false, 'Missed call from Alice Morgan'));
    expect(find.text('Missed call from Alice Morgan'), findsOneWidget);
  });

  testWidgets('activity shows in the header and stops', (tester) async {
    final s = await open(tester, 'h1');
    await simulator(tester);
    await inSheet(tester, find.widgetWithText(ChoiceChip, 'recording audio'));
    expect(find.text('recording audio'), findsOneWidget);
    await simulator(tester);
    await inSheet(tester, find.widgetWithText(ChoiceChip, 'typing'));
    expect(find.text('typing'), findsOneWidget);
    expect(find.byType(TypingDots), findsOneWidget);
    await simulator(tester);
    await inSheet(tester, find.widgetWithText(ActionChip, 'Stop'));
    expect(s.activities, isEmpty);
    expect(find.text('online'), findsOneWidget);

    s.contact('c1')!.presence = Presence.withinWeek;
    s.saveContact(s.contact('c1')!);
    await tester.pump();
    expect(find.text('last seen within a week'), findsOneWidget);
  });

  testWidgets('group activity names the member', (tester) async {
    await open(tester, 'g1');
    await simulator(tester);
    await inSheet(tester, find.widgetWithText(ChoiceChip, 'Clara'));
    await inSheet(tester, find.widgetWithText(ChoiceChip, 'sending a photo'));
    expect(find.text('Clara is sending a photo'), findsOneWidget);
  });

  testWidgets('auto-reply toggle and mark as read', (tester) async {
    final s = testStore();
    final sent = s.send('h2', 'seen?', status: MessageStatus.sent);
    await open(tester, 'h2', store: s);
    await simulator(tester);
    await inSheet(tester, find.text('Mark as read by them'));
    expect(sent.status, MessageStatus.read);
    await simulator(tester);
    await inSheet(tester, find.text('Auto-reply'));
    expect(s.chat('h2')!.autoReply, isTrue);
  });

  testWidgets('wallpaper and secret style are per chat', (tester) async {
    final s = await open(tester, 'h1');
    await simulator(tester);
    await inSheet(tester, find.text('Secret chat style'));
    await inSheet(tester, find.byKey(const ValueKey('wallpaper-${0xFF263238}')));
    await tester.tapAt(const Offset(20, 40));
    await settle(tester);
    expect(s.chat('h1')!.secret, isTrue);
    expect(tester.widget<Wallpaper>(find.byType(Wallpaper)).color, 0xFF263238);
    expect(find.byIcon(Icons.lock), findsOneWidget);
    expect(tester.widget<Text>(find.text('Alice Morgan')).style!.color, isNotNull);
    expect(s.chat('h2')!.wallpaper, isNull);
  });

  testWidgets('playback reveals messages without changing data', (tester) async {
    final s = testStore();
    await open(tester, 'h1', store: s, controls: true);
    final before = jsonEncode(s.chat('h1')!.toJson());
    await simulator(tester);
    await inSheet(tester, find.text('Play conversation'));
    expect(find.byTooltip('Stop playback'), findsOneWidget);
    expect(find.textContaining('Are we still on', findRichText: true), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('typing'), findsOneWidget);
    expect(find.byType(TypingDots), findsOneWidget);
    // Skip to the next message, then the one after.
    await tester.tapAt(const Offset(195, 300));
    await settle(tester);
    expect(find.textContaining('Are we still on', findRichText: true), findsOneWidget);
    expect(find.textContaining('I booked the table', findRichText: true), findsNothing);
    await tester.tapAt(const Offset(195, 300));
    await settle(tester);
    expect(find.textContaining('I booked the table', findRichText: true), findsOneWidget);
    // Left alone, it finishes and returns to the chat.
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(find.byTooltip('Stop playback'), findsNothing);
    expect(find.byKey(const ValueKey('sim-side')), findsOneWidget);
    expect(jsonEncode(s.chat('h1')!.toJson()), before);
  });

  testWidgets('playback can be sped up, stopped and disposed', (tester) async {
    await open(tester, 'h1');
    await simulator(tester);
    // Not through inSheet, which would scroll the row below out of reach.
    await tester.tap(find.widgetWithText(ChoiceChip, '2x'));
    await settle(tester);
    await inSheet(tester, find.text('Play conversation'));
    await tap(tester, find.text('2x'));
    expect(find.text('4x'), findsOneWidget);
    await tap(tester, find.byTooltip('Stop playback'));
    expect(find.byTooltip('More options'), findsOneWidget);
    await simulator(tester);
    await inSheet(tester, find.text('Play conversation'));
    // Leaving mid-playback must not leave timers behind (checked by the binding).
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('photos from the camera and gallery are copied in', (tester) async {
    devices
      ..photo = file('shot.png', png)
      ..images = [file('one.png', png), file('two.png', png)];
    final s = await open(tester, 'h1');
    await attach(tester);
    await tap(tester, find.text('Camera'));
    await io(tester);
    var m = s.chat('h1')!.last!;
    expect((m.type, m.fileName, m.fileSize, m.seed), (MessageType.photo, 'shot.png', png.length, 1500));
    expect(Media.resolve(m.media)!.readAsBytesSync(), png);
    expect(find.byType(Image), findsOneWidget);

    await attach(tester);
    await tap(tester, find.text('Photos'));
    await io(tester);
    expect(s.chat('h1')!.last!.fileName, 'two.png');

    await tap(tester, find.byKey(ValueKey('media-${s.chat('h1')!.last!.id}')));
    expect(find.byType(PhotoViewer), findsOneWidget);
    await io(tester);
    expect(find.descendant(of: find.byType(PhotoViewer), matching: find.byType(Image)), findsOneWidget);
  });

  testWidgets('videos play full screen', (tester) async {
    devices.clip = file('trip.mp4');
    final s = await open(tester, 'h1');
    await attach(tester);
    await tap(tester, find.text('Videos'));
    await io(tester);
    final m = s.chat('h1')!.last!;
    expect((m.type, m.duration, m.fileName, m.fileSize), (MessageType.video, 12, 'trip.mp4', 2048));
    expect(find.text('0:12'), findsOneWidget);
    await tap(tester, find.byKey(ValueKey('media-${m.id}')));
    expect(find.byType(VideoScreen), findsOneWidget);
    expect(devices.videos.single.playing, isTrue);
    await tap(tester, find.byTooltip('Pause'));
    expect(devices.videos.single.playing, isFalse);
    await tap(tester, find.byType(BackButton));
    expect(devices.videos.single.disposed, isTrue);
  });

  testWidgets('documents and audio keep name and size', (tester) async {
    devices.files = [file('plan.pdf')];
    final s = await open(tester, 'h1');
    await attach(tester);
    await tap(tester, find.text('File'));
    await tap(tester, find.text('Choose a document'));
    await io(tester);
    expect(find.text('2.0 KB · PDF'), findsOneWidget);

    devices.files = [file('song.mp3')];
    await attach(tester);
    await tap(tester, find.text('File'));
    await tap(tester, find.text('Choose music or audio'));
    await io(tester);
    final m = s.chat('h1')!.last!;
    expect((m.type, m.duration, m.fileName), (MessageType.audio, 12, 'song.mp3'));
    await tap(tester, find.byKey(ValueKey('play-${m.id}')));
    final player = devices.players.single;
    player.positions.add(const Duration(seconds: 6));
    await tester.pump();
    expect(find.text('0:06 · 2.0 KB'), findsOneWidget);
    await tap(tester, find.text('1X'));
    await tap(tester, find.byKey(ValueKey('play-${m.id}')));
    await tap(tester, find.byKey(ValueKey('play-${m.id}')));
    expect(player.log, ['play', 'rate 2.0', 'pause', 'resume']);
    player.done.add(null);
    await tester.pump();
    expect(find.text('0:12 · 2.0 KB'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    expect(player.log.last, 'dispose');
  });

  testWidgets('cancelled and failing pickers are harmless', (tester) async {
    final s = await open(tester, 'h1');
    final count = s.chat('h1')!.messages.length;
    await attach(tester);
    await tap(tester, find.text('Camera'));
    await io(tester);
    expect(find.text('Videos'), findsOneWidget); // Sheet still open.
    devices.fail = true;
    await tap(tester, find.text('Photos'));
    await io(tester);
    expect(find.textContaining('Could not attach'), findsOneWidget);
    expect(s.chat('h1')!.messages.length, count);
  });

  testWidgets('voice is recorded to a file and played back', (tester) async {
    final s = await open(tester, 'h1');
    await record(tester);
    await io(tester);
    final m = s.chat('h1')!.last!;
    expect((m.type, m.duration, m.fileSize), (MessageType.voice, 2, 4));
    expect(Media.resolve(m.media)!.path, devices.mic.path);
    await tap(tester, find.byKey(ValueKey('play-${m.id}')));
    expect(devices.players.single.log, ['play']);

    final count = s.chat('h1')!.messages.length;
    await record(tester, cancel: true);
    await io(tester);
    expect(devices.mic.cancelled, isTrue);
    expect(File(devices.mic.path!).existsSync(), isFalse);
    expect(s.chat('h1')!.messages.length, count);
  });

  testWidgets('without a microphone the voice note is labelled as simulated', (tester) async {
    devices.mic.available = false;
    final s = await open(tester, 'h1');
    final g = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey('mic'))));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Simulated'), findsOneWidget);
    await g.up();
    await settle(tester);
    final m = s.chat('h1')!.last!;
    expect((m.type, m.media), (MessageType.voice, null));
    expect(find.textContaining('sent a simulated voice note'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
    await tap(tester, find.byKey(ValueKey('play-${m.id}')));
    expect(find.text('Simulated playback: no audio'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('missing files show placeholders instead of failing', (tester) async {
    final s = testStore();
    s.clearHistory('h2');
    final photo = s.send('h2', '', type: MessageType.photo, media: 'gone.jpg', seed: 1000);
    final video = s.send('h2', '', type: MessageType.video, media: 'gone.mp4');
    s.send('h2', 'gone.pdf', type: MessageType.file, media: 'gone.pdf');
    await open(tester, 'h2', store: s);
    expect(find.text('Photo unavailable'), findsOneWidget);
    expect(find.text('Video unavailable'), findsOneWidget);
    await tap(tester, find.byKey(ValueKey('media-${video.id}')));
    expect(find.text('This video is missing from the device'), findsOneWidget);
    await tap(tester, find.byKey(ValueKey('media-${photo.id}')));
    expect(find.byType(PhotoViewer), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("a day's date pill moves that day, into the past or future", (tester) async {
    final s = await open(tester, 'h1');
    List<String> texts() => [for (final m in s.chat('h1')!.messages) m.text];
    final order = texts();
    // Yesterday (June 14) to June 10.
    await tap(tester, find.byKey(const ValueKey('date-2026-6-14')));
    expect(find.text("Change this day's date"), findsOneWidget);
    await tap(tester, find.text("Change this day's date"));
    await tap(tester, find.descendant(of: find.byType(DatePickerDialog), matching: find.text('10')).first);
    await tap(tester, find.text('OK'));
    expect(s.chat('h1')!.messages.take(3).map((m) => (m.time.day, m.time.hour, m.time.minute)),
        [(10, 13, 30), (10, 13, 35), (10, 13, 40)]);
    expect(texts(), order);
    expect(find.text('June 10'), findsOneWidget);
    expect(find.text('Yesterday'), findsNothing);

    await tap(tester, find.text('Undo'));
    expect(s.chat('h1')!.messages.first.time.day, 14);
    expect(find.text('Yesterday'), findsOneWidget);

    // Into the future: it now sorts after today's messages.
    await tap(tester, find.byKey(const ValueKey('date-2026-6-14')));
    await tap(tester, find.text("Change this day's date"));
    await tap(tester, find.descendant(of: find.byType(DatePickerDialog), matching: find.text('20')).first);
    await tap(tester, find.text('OK'));
    expect(s.chat('h1')!.last!.text, 'Perfect 🎉');
    expect(find.text('June 20'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
  });

  testWidgets('the whole conversation shifts by chip or to a chosen end date', (tester) async {
    final s = await open(tester, 'h1');
    List<int> days() => [for (final m in s.chat('h1')!.messages) m.time.day];
    final before = days();
    await tap(tester, find.byKey(const ValueKey('date-2026-6-15')));
    await inSheet(tester, find.widgetWithText(ActionChip, '−1 week'));
    expect(days(), [for (final d in before) d - 7]);
    expect(find.text('June 8'), findsOneWidget);
    expect(find.text('June 7'), findsOneWidget);

    await tap(tester, find.byKey(const ValueKey('date-2026-6-8')));
    await inSheet(tester, find.text('Move conversation so it ends on…'));
    await tap(tester, find.descendant(of: find.byType(DatePickerDialog), matching: find.text('25')).first);
    await tap(tester, find.text('OK'));
    expect(days(), [for (final d in before) d + 10]);
    expect(find.text('June 25'), findsOneWidget);
    expect(find.text('Today'), findsNothing);
  });

  testWidgets('separators show the year only when it differs', (tester) async {
    final s = testStore();
    s.clearHistory('h2');
    for (final (text, time) in [
      ('long ago', DateTime(2025, 10, 29, 9)),
      ('now', fixedNow),
      ('next year', DateTime(2027, 1, 2, 9)),
      ('tomorrow', DateTime(2026, 6, 16, 9)),
    ]) {
      s.send('h2', text, time: time, status: MessageStatus.read);
    }
    await open(tester, 'h2', store: s);
    for (final label in ['October 29, 2025', 'Today', 'June 16', 'January 2, 2027']) {
      expect(find.text(label), findsOneWidget);
    }
    double y(String t) => tester.getCenter(find.text(t)).dy;
    expect(y('October 29, 2025') < y('Today'), isTrue);
    expect(y('Today') < y('June 16') && y('June 16') < y('January 2, 2027'), isTrue);
  });

  testWidgets('a new date from the pill dates what is written next', (tester) async {
    final s = await open(tester, 'h1');
    await tap(tester, find.byKey(const ValueKey('date-2026-6-14')));
    await tap(tester, find.text('Write new messages on this day'));
    expect(s.chat('h1')!.timeCursor, DateTime(2026, 6, 14, 13, 41));
    await say(tester, 'slipped in');
    final all = s.chat('h1')!.messages;
    expect(all[3].text, 'slipped in');
    // The jump to a message placed mid-history ends.
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('tapping a time, or just beside it, changes it', (tester) async {
    final s = await open(tester, 'h1');
    final m = s.chat('h1')!.last!;
    Future<void> openedThenPick() async {
      await settle(tester);
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tap(tester, find.descendant(of: find.byType(DatePickerDialog), matching: find.text('10')).first);
      await tap(tester, find.text('OK'));
      await tap(tester, find.text('OK'));
      // The jump to the moved message and its highlight.
      await tester.pump(const Duration(seconds: 2));
      await settle(tester);
    }

    // Below the digits: outside them, inside the 40 dp target.
    final time = tester.getRect(find.byKey(ValueKey('time-${m.id}')));
    await tester.tapAt(time.center + const Offset(0, 12));
    await tester.pump(const Duration(milliseconds: 400));
    await openedThenPick();
    expect((m.time.day, m.time.hour, m.time.minute), (10, 14, 28));
    expect(s.chat('h1')!.messages.first, same(m));

    await tap(tester, find.byKey(ValueKey('time-${m.id}')));
    await openedThenPick();
    expect(m.time.day, 10);
  });

  testWidgets('the long-press menu changes a time, also of a notice', (tester) async {
    final s = testStore();
    final notice = s.send('h1', 'Alice joined', type: MessageType.service, status: MessageStatus.read);
    await open(tester, 'h1', store: s);
    await menu(tester, find.text('Alice joined'));
    await tap(tester, find.text('Change time'));
    await tap(tester, find.descendant(of: find.byType(DatePickerDialog), matching: find.text('1')).first);
    await tap(tester, find.text('OK'));
    await tap(tester, find.text('OK'));
    await tester.pump(const Duration(seconds: 2));
    expect(notice.time.day, 1);
    expect(s.chat('h1')!.messages.first, same(notice));
  });

  testWidgets('selected messages move to another date together', (tester) async {
    final s = await open(tester, 'h1');
    final all = s.chat('h1')!.messages;
    final a = all.last, b = all[all.length - 3];
    await menu(tester, message('Call me when you get'));
    await tap(tester, find.text('Select'));
    await tap(tester, message('That is gorgeous'));
    await tap(tester, find.byTooltip('Change date'));
    await tap(tester, find.descendant(of: find.byType(DatePickerDialog), matching: find.text('3')).first);
    await tap(tester, find.text('OK'));
    expect((a.time.day, b.time.day), (3, 3));
    expect(s.chat('h1')!.messages.take(2), [b, a]);
    expect(find.byTooltip('Cancel selection'), findsNothing);
  });

  testWidgets('changed dates and flags survive a restart', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    AppStore load() => AppStore(prefs: prefs, clock: () => fixedNow, simulate: false);
    final s = load();
    final id = s.chat('h1')!.last!.id;
    s.updateMessage('h1', id, (m) {
      m.time = DateTime(2025, 1, 5, 8, 15);
      m.notDownloaded = true;
    });
    s.moveDay('h1', DateTime(2026, 6, 14), DateTime(2027, 3, 1));
    s.chat('h1')!.addContactBar = true;
    s.saveChat(s.chat('h1')!);

    final again = load().chat('h1')!;
    expect(again.messages.first.id, id);
    expect(again.messages.first.time, DateTime(2025, 1, 5, 8, 15));
    expect(again.messages.first.notDownloaded, isTrue);
    expect(again.last!.time, DateTime(2027, 3, 1, 13, 40));
    expect(again.addContactBar, isTrue);
  });

  testWidgets('a file not yet downloaded is fetched with a tap', (tester) async {
    final s = testStore();
    s.clearHistory('h2');
    final photo = s.send('h2', '', type: MessageType.photo, senderId: 'c2', fileSize: 116634);
    final doc = s.send('h2', 'a.pdf', type: MessageType.file, senderId: 'c2');
    photo.notDownloaded = doc.notDownloaded = true;
    await open(tester, 'h2', store: s);
    expect(find.textContaining('113.9 KB', findRichText: true), findsOneWidget);
    await tap(tester, find.byKey(ValueKey('download-${photo.id}')));
    await tester.pump(const Duration(seconds: 1));
    expect(photo.notDownloaded, isFalse);
    expect(find.byType(PhotoViewer), findsNothing);
    await tap(tester, find.text('a.pdf'));
    await tester.pump(const Duration(seconds: 1));
    expect(doc.notDownloaded, isFalse);
    expect(find.byIcon(Icons.arrow_downward), findsNothing);
  });

  testWidgets('the editor marks media as not downloaded', (tester) async {
    final s = testStore();
    final photo = s.chat('h1')!.messages.firstWhere((m) => m.type == MessageType.photo);
    await pumpScreen(tester, MessageEditor(chatId: 'h1', messageId: photo.id), store: s);
    await tap(tester, find.text('Not downloaded yet'));
    await tap(tester, find.byTooltip('Save message'));
    expect(photo.notDownloaded, isTrue);
  });

  testWidgets('the add-to-contacts bar is set in the simulator and dismissed', (tester) async {
    final s = await open(tester, 'h1');
    expect(find.text('Add Alice to Contacts'), findsNothing);
    await simulator(tester);
    await inSheet(tester, find.text('"Add to Contacts" bar'));
    await tester.tapAt(const Offset(20, 40));
    await settle(tester);
    expect(find.text('Add Alice to Contacts'), findsOneWidget);
    await tap(tester, find.byTooltip('Dismiss'));
    expect(find.text('Add Alice to Contacts'), findsNothing);
    expect(s.chat('h1')!.addContactBar, isFalse);
  });

  testWidgets('the header avatar and the menu open quick editing', (tester) async {
    await open(tester, 'h1');
    final more = find.byKey(const ValueKey('quick-more'));
    await tap(tester, find.byKey(const ValueKey('header-avatar')));
    expect(more, findsOneWidget);
    await tester.tapAt(const Offset(20, 40));
    await settle(tester);
    await tap(tester, find.byTooltip('More options'));
    await tap(tester, find.text('Edit name, photo & status'));
    expect(more, findsOneWidget);
  });

  testWidgets("holding a member's picture edits that person", (tester) async {
    final s = await open(tester, 'g1');
    final m = s.chat('g1')!.last!;
    await tester.longPress(find.byKey(ValueKey('avatar-${m.id}')));
    await settle(tester);
    expect(find.byKey(const ValueKey('quick-more')), findsOneWidget);
    expect(find.text('Change time'), findsNothing);
  });

  testWidgets('everything fits a 320x568 phone, with targets to touch', (tester) async {
    final s = testStore();
    final c = s.chat('g1')!
      ..title = 'A group with a very long name indeed'
      ..timeCursor = DateTime(2025, 12, 28, 22, 5);
    s.setToggle('sim.showControls.g1', true);
    s.togglePinMessage('g1', c.messages.last.id);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    Widget app(String id) => StoreScope(
        store: s,
        child: MaterialApp(theme: tgTheme(Brightness.dark), home: ChatScreen(chatId: id)));
    await tester.pumpWidget(app('g1'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    for (final f in [
      find.byTooltip('Back'),
      find.byTooltip('Search'),
      find.byTooltip('More options'),
      find.byKey(const ValueKey('header-avatar')),
      find.byTooltip('Emoji'),
      find.byTooltip('Attach'),
      find.byKey(const ValueKey('mic')),
      find.byKey(const ValueKey('sim-time-reset')),
      find.byKey(const ValueKey('side-c4')),
    ]) {
      expect(tester.getSize(f).height, greaterThanOrEqualTo(40), reason: '$f');
      expect(tester.getSize(f).width, greaterThanOrEqualTo(40), reason: '$f');
    }
    // Selection, search and the date sheet too.
    await menu(tester, find.byKey(ValueKey('message-${c.messages.last.id}')));
    await tap(tester, find.text('Select'));
    expect(tester.takeException(), isNull);
    await tap(tester, find.byTooltip('Cancel selection'));
    await tap(tester, find.byTooltip('Search'));
    expect(tester.takeException(), isNull);
    await tap(tester, find.byTooltip('Close search'));
    await tester.drag(find.byType(ListView).first, const Offset(0, 2000));
    await settle(tester);
    await tap(tester, find.byKey(const ValueKey('date-2026-6-15')));
    expect(find.text("Change this day's date"), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    final h = s.chat('h1')!
      ..addContactBar = true
      ..muted = true;
    s.saveChat(h);
    await tester.pumpWidget(app('h1'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    // And with text at double size.
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await settle(tester);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app('g1'));
    await settle(tester);
    expect(tester.takeException(), isNull);
  });
}
