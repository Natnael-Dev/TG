import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tg/data/media.dart';
import 'package:tg/data/models.dart';
import 'package:tg/data/store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime(2026, 6, 15, 14, 30);
  AppStore make([SharedPreferences? prefs]) =>
      AppStore(prefs: prefs, clock: () => now, simulate: false);

  test('either side can write, and a reply marks mine as read', () {
    final s = make();
    final mine = s.send('h2', 'hi', status: MessageStatus.sent);
    final theirs = s.send('h2', 'hello', senderId: 'c2');
    expect(theirs.outgoing, isFalse);
    expect(theirs.senderName, 'Ben Carter');
    expect(mine.status, MessageStatus.read);
  });

  test('history stays in time order and the time cursor advances', () {
    final s = make();
    final c = s.chat('h2')!..timeCursor = DateTime(2026, 1, 1, 9);
    final a = s.send('h2', 'first');
    final b = s.send('h2', 'second', senderId: 'c2');
    expect(c.messages.first, a);
    expect(b.time, DateTime(2026, 1, 1, 9, 1));
    s.updateMessage('h2', a.id, (m) => m.time = now.add(const Duration(days: 1)));
    expect(c.messages.last, a);
  });

  test('renaming a person updates their chat and group messages', () {
    final s = make();
    s.saveContact(s.contact('c2')!..name = 'Benjamin');
    expect(s.chat('h2')!.title, 'Benjamin');
    expect(s.chat('g1')!.messages.first.senderName, 'Benjamin');
  });

  test('custom identities, messages and settings survive a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = make(prefs);
    final chat = s.createPerson('Zed', photo: 'z.png');
    s.saveContact(s.contact(chat.contactId)!..presence = Presence.withinWeek);
    s.send(chat.id, 'clip', type: MessageType.video, media: 'v.mp4', senderId: chat.contactId, duration: 7);
    s.saveChat(chat..asSenderId = chat.contactId..wallpaper = 0xFF112233);

    final r = make(prefs);
    final restored = r.chat(chat.id)!;
    expect(restored.asSenderId, chat.contactId);
    expect(restored.wallpaper, 0xFF112233);
    expect(restored.messages.single.media, 'v.mp4');
    expect(r.contact(chat.contactId)!.presence, Presence.withinWeek);
    expect(r.photoOf(chat.id), 'z.png');
  });

  test('a backup restores everything and bad input changes nothing', () {
    final s = make();
    final backup = s.exportJson();
    s.removeAllData();
    expect(s.chats.single.id, 'saved');
    expect(s.importJson('{"format":"other"}'), isFalse);
    expect(s.importJson('nonsense'), isFalse);
    expect(s.chats, hasLength(1));
    expect(s.importJson(backup), isTrue);
    expect(s.chat('g1')!.memberIds, ['c2', 'c3', 'c4']);
  });

  test('a status chosen by hand survives a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = make(prefs);
    final m = s.send('h2', 'stuck');
    s.updateMessage('h2', m.id, (m) => m.status = MessageStatus.sent);
    s.updateMessage('h2', m.id, (m) => m.status = MessageStatus.sending);
    expect(make(prefs).chat('h2')!.messages.last.status, MessageStatus.sending);
  });

  test('dates move by calendar day, stay ordered and survive a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = make(prefs);
    final chat = s.createPerson('Zed');
    s.send(chat.id, 'a', time: DateTime(2026, 3, 1, 23, 50));
    s.send(chat.id, 'b', time: DateTime(2026, 3, 2, 0, 10));
    s.moveDay(chat.id, DateTime(2026, 3, 2), DateTime(2025, 1, 5));
    expect(chat.messages.map((m) => m.text), ['b', 'a']);
    expect(chat.messages.first.time, DateTime(2025, 1, 5, 0, 10));
    s.shiftChat(chat.id, 40);
    final restored = make(prefs).chat(chat.id)!;
    expect(restored.messages.map((m) => m.time),
        [DateTime(2025, 2, 14, 0, 10), DateTime(2026, 4, 10, 23, 50)]);
  });

  test('deleting a person removes their chat and membership', () {
    final s = make()..deleteContact('c2');
    expect(s.chat('h2'), isNull);
    expect(s.chat('g1')!.memberIds, ['c3', 'c4']);
  });

  test('attached files are copied into app storage', () async {
    final dir = await Directory.systemTemp.createTemp('tg');
    addTearDown(() => dir.delete(recursive: true));
    await Media.init(Directory('${dir.path}/media'));
    final source = File('${dir.path}/Report.PDF')..writeAsStringSync('x');
    final ref = await Media.import(source.path);
    source.deleteSync();
    expect(ref, endsWith('.pdf'));
    expect(Media.resolve(ref)!.readAsStringSync(), 'x');
    expect(Media.resolve('missing.png'), isNull);
  });
}
