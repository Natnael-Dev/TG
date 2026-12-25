import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tg/data/media.dart';
import 'package:tg/data/models.dart';
import 'package:tg/data/store.dart';
import 'package:tg/screens/chat/chat_screen.dart';
import 'package:tg/screens/chat/devices.dart';
import 'package:tg/screens/chat/photo_viewer.dart';

import 'support.dart';

const _wait = Duration(milliseconds: 500);

Future<AppStore> open(WidgetTester tester, String id,
    {AppStore? store, Brightness brightness = Brightness.light}) async {
  final s = store ?? testStore();
  await pumpScreen(tester, ChatScreen(chatId: id), store: s, brightness: brightness);
  await tester.pump(_wait);
  return s;
}

/// Advances past animations without waiting for endless ones.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Finder message(String text) => find.textContaining(text, findRichText: true).last;

Future<void> menuFor(WidgetTester tester, String text) async {
  await tester.longPress(message(text));
  await settle(tester);
}

Future<void> tapAndSettle(WidgetTester tester, Finder f) async {
  await tester.tap(f);
  await settle(tester);
}

/// A microphone that always works.
class _Mic implements VoiceRecorder {
  @override
  Future<bool> start(String path) async {
    File(path).writeAsBytesSync([0]);
    return true;
  }

  @override
  Future<void> stop() async {}
  @override
  Future<void> cancel() async {}
  @override
  void dispose() {}
}

class _Devices extends PluginDevices {
  @override
  VoiceRecorder recorder() => _Mic();
}

void main() {
  setUpAll(() async {
    await Media.init(Directory.systemTemp.createTempSync('chat_golden'));
    ChatDevices.instance = _Devices();
    await loadFonts();
    final emoji = File('/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf');
    if (emoji.existsSync()) {
      await (FontLoader('TgEmoji')
            ..addFont(emoji.readAsBytes().then((b) => ByteData.sublistView(b))))
          .load();
    }
  });

  testWidgets('opening marks read and tracks the open chat', (tester) async {
    final s = await open(tester, 'h1');
    expect(s.chat('h1')!.unread, 0);
    expect(s.openChatId, 'h1');
    expect(find.text('online'), findsOneWidget);
    expect(find.text('Unread Messages'), findsOneWidget);
  });

  testWidgets('typing text switches mic to send and sends', (tester) async {
    final s = await open(tester, 'h1');
    expect(find.byKey(const ValueKey('mic')), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'On my way');
    await tester.pump();
    await tapAndSettle(tester, find.byKey(const ValueKey('send')));
    expect(s.chat('h1')!.last!.text, 'On my way');
    expect(find.byKey(const ValueKey('mic')), findsOneWidget);
  });

  testWidgets('draft is restored and saved', (tester) async {
    final s = await open(tester, 'h3');
    expect(find.text('About tomorrow'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'New draft');
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(s.chat('h3')!.draft, 'New draft');
    expect(s.openChatId, isNull);
  });

  testWidgets('reply, edit, pin, unpin and delete from the menu', (tester) async {
    final s = await open(tester, 'h1');
    await menuFor(tester, 'Call me when you get');
    await tapAndSettle(tester, find.text('Reply'));
    expect(find.text('Reply to Alice Morgan'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Sure');
    await tester.pump();
    await tapAndSettle(tester, find.byKey(const ValueKey('send')));
    expect(s.chat('h1')!.last!.replyToId, isNotNull);

    await menuFor(tester, 'Sure');
    await tapAndSettle(tester, find.text('Edit'));
    await tester.enterText(find.byType(TextField), 'Sure thing');
    await tester.pump();
    await tapAndSettle(tester, find.byKey(const ValueKey('send')));
    expect(s.chat('h1')!.last!.text, 'Sure thing');
    expect(s.chat('h1')!.last!.edited, isTrue);

    await menuFor(tester, 'Sure thing');
    await tapAndSettle(tester, find.text('Pin'));
    expect(find.text('Pinned Message'), findsOneWidget);
    await tapAndSettle(tester, find.byTooltip('Unpin'));
    await tapAndSettle(tester, find.widgetWithText(TextButton, 'Unpin'));
    expect(find.text('Pinned Message'), findsNothing);

    await menuFor(tester, 'Sure thing');
    await tapAndSettle(tester, find.text('Delete'));
    await tapAndSettle(tester, find.widgetWithText(TextButton, 'Delete'));
    expect(s.chat('h1')!.messages.where((m) => m.text == 'Sure thing'), isEmpty);
  });

  testWidgets('copy puts the text on the clipboard', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = call.arguments['text'] as String;
      return null;
    });
    await open(tester, 'h1');
    await menuFor(tester, 'Call me when you get');
    await tapAndSettle(tester, find.text('Copy'));
    expect(copied, 'Call me when you get a minute');
    expect(find.text('Copied to clipboard'), findsOneWidget);
  });

  testWidgets('menu reaction and double tap toggle reactions', (tester) async {
    final s = await open(tester, 'h1');
    final last = s.chat('h1')!.last!;
    await menuFor(tester, 'Call me when you get');
    await tapAndSettle(tester, find.text('🔥'));
    expect(last.myReaction, '🔥');
    await tester.tap(message('Call me when you get'));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(message('Call me when you get'));
    await settle(tester);
    expect(last.myReaction, '❤️');
  });

  testWidgets('swipe left replies', (tester) async {
    await open(tester, 'h1');
    await tester.drag(message('Call me when you get'), const Offset(-120, 0));
    await settle(tester);
    expect(find.text('Reply to Alice Morgan'), findsOneWidget);
    await tapAndSettle(tester, find.byTooltip('Cancel'));
    expect(find.text('Reply to Alice Morgan'), findsNothing);
  });

  testWidgets('select several messages and forward them', (tester) async {
    final s = await open(tester, 'h1');
    await menuFor(tester, 'Call me when you get');
    await tapAndSettle(tester, find.text('Select'));
    await tapAndSettle(tester, message('That is gorgeous'));
    expect(find.text('2'), findsOneWidget);
    await tapAndSettle(tester, find.byTooltip('Forward'));
    await tapAndSettle(tester, find.text('Ben Carter'));
    final got = s.chat('h2')!.messages;
    expect(got[got.length - 2].forwardedFrom, s.me.name);
    expect(got.last.forwardedFrom, 'Alice Morgan');
    expect(find.byTooltip('Cancel selection'), findsNothing);
  });

  testWidgets('search finds and counts matches', (tester) async {
    await open(tester, 'h1');
    await tapAndSettle(tester, find.byTooltip('Search'));
    await tester.enterText(find.byType(TextField).first, 'you');
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);
    expect(find.text('1 of 2'), findsNothing);
    expect(find.textContaining(' of '), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'zzz');
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('No results'), findsOneWidget);
    await tapAndSettle(tester, find.byTooltip('Close search'));
    expect(find.byTooltip('Back'), findsOneWidget);
  });

  testWidgets('overflow mutes and clears, then greeting restarts', (tester) async {
    final s = await open(tester, 'h1');
    await tapAndSettle(tester, find.byTooltip('More options'));
    await tapAndSettle(tester, find.text('Mute'));
    expect(s.chat('h1')!.muted, isTrue);
    await tapAndSettle(tester, find.byTooltip('More options'));
    await tapAndSettle(tester, find.text('Clear history'));
    await tapAndSettle(tester, find.widgetWithText(TextButton, 'Clear'));
    expect(find.text('No messages here yet...'), findsOneWidget);
    await tapAndSettle(tester, find.byTooltip('Send greeting'));
    expect(s.chat('h1')!.last!.text, '👋');
  });

  testWidgets('delete chat removes it', (tester) async {
    final s = await open(tester, 'h1');
    await tapAndSettle(tester, find.byTooltip('More options'));
    await tapAndSettle(tester, find.text('Delete chat'));
    await tapAndSettle(tester, find.widgetWithText(TextButton, 'Delete'));
    expect(s.chat('h1'), isNull);
  });

  testWidgets('holding the mic records a voice message', (tester) async {
    final s = await open(tester, 'h1');
    final count = s.chat('h1')!.messages.length;
    var g = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey('mic'))));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(seconds: 2));
    expect(find.textContaining('Slide to cancel'), findsOneWidget);
    await g.up();
    await settle(tester);
    expect(s.chat('h1')!.messages.length, count + 1);
    expect(s.chat('h1')!.last!.type, MessageType.voice);
    expect(s.chat('h1')!.last!.duration, 2);

    g = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey('mic'))));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(seconds: 2));
    await g.moveBy(const Offset(-150, 0));
    await g.up();
    await settle(tester);
    expect(s.chat('h1')!.messages.length, count + 1);
    expect(find.textContaining('Slide to cancel'), findsNothing);
  });

  testWidgets('slide up locks recording', (tester) async {
    final s = await open(tester, 'h1');
    final g = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey('mic'))));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(seconds: 3));
    await g.moveBy(const Offset(0, -120));
    await g.up();
    await tester.pump();
    expect(find.text('CANCEL'), findsOneWidget);
    await tapAndSettle(tester, find.bySemanticsLabel('Send voice message'));
    expect(s.chat('h1')!.last!.type, MessageType.voice);
  });

  testWidgets('emoji panel inserts and deletes', (tester) async {
    await open(tester, 'h1');
    await tapAndSettle(tester, find.byTooltip('Emoji'));
    await tapAndSettle(tester, find.text('😀'));
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '😀');
    await tapAndSettle(tester, find.byTooltip('Backspace'));
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '');
  });

  testWidgets('attach sends photos and a new poll', (tester) async {
    final s = await open(tester, 'g1');
    await tapAndSettle(tester, find.byTooltip('Attach'));
    await tapAndSettle(tester, find.byKey(const ValueKey('gallery-2')));
    await tester.enterText(find.widgetWithText(TextField, 'Add a caption...'), 'Summit');
    await tapAndSettle(tester, find.byTooltip('Send photos'));
    expect(s.chat('g1')!.last!.type, MessageType.photo);
    expect(s.chat('g1')!.last!.text, 'Summit');

    await tapAndSettle(tester, find.byTooltip('Attach'));
    await tapAndSettle(tester, find.text('Poll'));
    await tester.enterText(find.widgetWithText(TextField, 'Ask a question'), 'Snacks?');
    await tester.enterText(find.widgetWithText(TextField, 'Option 1'), 'Apples');
    await tester.enterText(find.widgetWithText(TextField, 'Option 2'), 'Nuts');
    await tester.pump();
    await tapAndSettle(tester, find.text('Create poll'));
    expect(s.chat('g1')!.last!.options, ['Apples', 'Nuts']);
  });

  testWidgets('voting shows results', (tester) async {
    final s = await open(tester, 'g1');
    await tapAndSettle(tester, find.text('Lake path'));
    expect(s.chat('g1')!.messages.firstWhere((m) => m.type == MessageType.poll).myVote, 1);
    expect(find.text('18 votes'), findsOneWidget);
    expect(find.text('56%'), findsOneWidget);
  });

  testWidgets('photo opens the viewer and can be closed', (tester) async {
    final s = await open(tester, 'h1');
    final photo = s.chat('h1')!.messages.firstWhere((m) => m.type == MessageType.photo);
    await tapAndSettle(tester, find.byKey(ValueKey('media-${photo.id}')));
    expect(find.byType(PhotoViewer), findsOneWidget);
    expect(find.text('1 of 1'), findsOneWidget);
    await tester.drag(find.byType(PhotoViewer), const Offset(0, 250));
    await settle(tester);
    expect(find.byType(PhotoViewer), findsNothing);
  });

  testWidgets('subscribed channel offers mute only and shows views', (tester) async {
    final s = await open(tester, 'ch1');
    expect(find.byType(TextField), findsNothing);
    expect(find.text('48.2K'), findsOneWidget);
    expect(find.text('18.4K subscribers'), findsOneWidget);
    await tapAndSettle(tester, find.text('MUTE'));
    expect(s.chat('ch1')!.muted, isTrue);
    expect(find.text('UNMUTE'), findsOneWidget);
  });

  testWidgets('blocked user can be unblocked', (tester) async {
    final s = testStore()..setBlocked('c1', true);
    await open(tester, 'h1', store: s);
    await tapAndSettle(tester, find.byTooltip('More options'));
    expect(find.text('Call'), findsNothing);
    await tester.tapAt(const Offset(20, 400));
    await settle(tester);
    await tapAndSettle(tester, find.text('UNBLOCK USER'));
    expect(s.blocked, isEmpty);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('scroll button returns to the newest message', (tester) async {
    final s = testStore();
    for (var i = 0; i < 40; i++) {
      s.send('h1', 'line $i');
    }
    await open(tester, 'h1', store: s);
    await tester.drag(find.byType(ListView), const Offset(0, 600));
    await settle(tester);
    await tapAndSettle(tester, find.byTooltip('Scroll to bottom'));
    expect(find.byTooltip('Scroll to bottom'), findsNothing);
  });

  for (final b in Brightness.values) {
    testWidgets('golden private ${b.name}', (tester) async {
      await open(tester, 'h1', brightness: b);
      await snapshot('chat_private_${b.name}');
    });

    testWidgets('golden group ${b.name}', (tester) async {
      final s = testStore();
      final poll = s.chat('g1')!.messages.firstWhere((m) => m.type == MessageType.poll);
      s.vote('g1', poll.id, 1);
      s.togglePinMessage('g1', poll.id);
      s.react('g1', s.chat('g1')!.last!.id, '👍');
      s.send('g1', 'Count me in!', replyToId: s.chat('g1')!.last!.id);
      s.chat('g1')!.unread = 0;
      s.setActivity('g1', ActivityKind.typing, senderId: 'c3');
      await open(tester, 'g1', store: s, brightness: b);
      await snapshot('chat_group_${b.name}');
    });

    testWidgets('golden menu ${b.name}', (tester) async {
      // Real shadows instead of the black outlines tests draw by default.
      debugDisableShadows = false;
      try {
        await open(tester, 'h1', brightness: b);
        await menuFor(tester, 'That is gorgeous');
        await snapshot('chat_menu_${b.name}');
      } finally {
        debugDisableShadows = true;
      }
    });

    testWidgets('golden emoji ${b.name}', (tester) async {
      await open(tester, 'h1', brightness: b);
      await tapAndSettle(tester, find.byTooltip('Emoji'));
      await snapshot('chat_emoji_${b.name}');
    });
  }

  testWidgets('golden channel', (tester) async {
    await open(tester, 'ch1');
    await snapshot('chat_channel');
  });

  testWidgets('golden media types', (tester) async {
    final s = testStore();
    s.clearHistory('h2');
    s.send('h2', '', type: MessageType.location);
    s.send('h2', 'Alice Morgan\n+1 555 0101', type: MessageType.contact);
    s.send('h2', 'notes.pdf', type: MessageType.file, forwardedFrom: 'Clara Weiss');
    s.send('h2', '', type: MessageType.voice, duration: 23, seed: 3);
    await open(tester, 'h2', store: s);
    await snapshot('chat_types');
  });

  testWidgets('golden attach and recording', (tester) async {
    await open(tester, 'h1');
    await tapAndSettle(tester, find.byTooltip('Attach'));
    await tapAndSettle(tester, find.byKey(const ValueKey('gallery-2')));
    await snapshot('chat_attach');
    await tester.tapAt(const Offset(20, 40));
    await settle(tester);
    final g = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey('mic'))));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(seconds: 3));
    await snapshot('chat_recording');
    await g.cancel();
  });

  for (final b in Brightness.values) {
    testWidgets('golden simulator ${b.name}', (tester) async {
      final s = testStore();
      s.clearHistory('h1');
      s.send('h1', '', type: MessageType.service, status: MessageStatus.read);
      s.chat('h1')!.messages.single
        ..text = 'Missed call from Alice Morgan'
        ..outgoing = false;
      s.send('h1', 'Did you get my parcel?', senderId: 'c1');
      s.send('h1', '', type: MessageType.sticker, seed: 2, status: MessageStatus.read);
      s.send('h1', '', type: MessageType.video, senderId: 'c1', media: 'v.mp4', duration: 12);
      s.send('h1', '',
          type: MessageType.audio, fileName: 'evening-song.mp3', fileSize: 3400000, duration: 184);
      s.send('h1', 'Old pier', type: MessageType.location, senderId: 'c1');
      s.send('h1', 'This one failed', status: MessageStatus.failed);
      File('${Media.newFile('mp4').parent.path}/v.mp4').writeAsBytesSync([0]);
      s.chat('h1')!
        ..secret = true
        ..asSenderId = 'c1'
        ..timeCursor = DateTime(2026, 6, 10, 9, 5);
      s.setActivity('h1', ActivityKind.recordingVoice, senderId: 'c1');
      s.setToggle('sim.showControls.h1', true);
      await open(tester, 'h1', store: s, brightness: b);
      await snapshot('chat_sim_${b.name}');
    });

    testWidgets('golden simulator sheet ${b.name}', (tester) async {
      await open(tester, 'g1', brightness: b);
      await tapAndSettle(tester, find.byTooltip('More options'));
      await tapAndSettle(tester, find.text('Simulator'));
      await snapshot('chat_sim_sheet_${b.name}');
    });
  }

  testWidgets('golden message editor', (tester) async {
    await open(tester, 'h1');
    await menuFor(tester, 'That is gorgeous');
    await tapAndSettle(tester, find.text('Customize'));
    await snapshot('chat_editor');
  });

  // The layout of the Telegram reference screenshots (360x800 dp with the
  // system bars' insets), filled with made-up data.
  for (final b in Brightness.values) {
    testWidgets('golden reference layout ${b.name}', (tester) async {
      final s = AppStore(clock: () => DateTime(2026, 12, 23, 11, 2), simulate: false)
        ..signedIn = true;
      s.clearHistory('h1');
      s.contact('c1')!
        ..name = 'Jordan Reed'
        ..presence = Presence.withinMonth;
      s.chat('h1')!
        ..title = '+1 555 0142019'
        ..muted = true
        ..addContactBar = true;
      s.send('h1', 'Hello  🙂', senderId: 'c1', time: DateTime(2026, 10, 29, 12, 20)).edited = true;
      s.send('h1', 'Yes?', time: DateTime(2026, 10, 29, 13, 28), status: MessageStatus.sent);
      s
          .send('h1', '',
              type: MessageType.photo,
              senderId: 'c1',
              seed: 5,
              fileSize: 116634,
              time: DateTime(2026, 10, 29, 13, 28))
          .notDownloaded = true;
      s.chat('h1')!
        ..unread = 0
        ..messages[1].status = MessageStatus.sent;
      await pumpScreen(tester, const ChatScreen(chatId: 'h1'), store: s, brightness: b);
      tester.view.physicalSize = const Size(720, 1600);
      tester.view.padding = const FakeViewPadding(top: 52, bottom: 96);
      tester.view.viewPadding = const FakeViewPadding(top: 52, bottom: 96);
      await settle(tester);
      await snapshot('chat_reference_${b.name}');
    });
  }

  testWidgets('golden date sheet', (tester) async {
    await open(tester, 'h1');
    await tapAndSettle(tester, find.byKey(const ValueKey('date-2026-6-14')));
    await snapshot('chat_date_sheet');
  });

  testWidgets('golden stickers', (tester) async {
    await open(tester, 'h1');
    await tapAndSettle(tester, find.byTooltip('Emoji'));
    await tapAndSettle(tester, find.byTooltip('Stickers'));
    await snapshot('chat_stickers');
  });
}
