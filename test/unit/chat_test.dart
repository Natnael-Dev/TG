import 'package:flutter_test/flutter_test.dart';
import 'package:tg/data/models.dart';
import 'package:tg/screens/chat/chat_common.dart';

void main() {
  test('only owned channels can be posted to', () {
    expect(canPost(Chat(id: 'ch1', title: 'Feed', kind: ChatKind.channel)), isFalse);
    expect(canPost(Chat(id: 'mine', title: 'Mine', kind: ChatKind.channel, isAdmin: true)), isTrue);
    expect(canPost(Chat(id: 'g1', title: 'Group', kind: ChatKind.group)), isTrue);
  });

  test('quotes name the author', () {
    final chat = Chat(id: 'h', title: 'Alice');
    final time = DateTime(2026);
    expect(authorName(chat, Message(id: '1', time: time, outgoing: true)), 'You');
    expect(authorName(chat, Message(id: '2', time: time)), 'Alice');
    expect(authorName(chat, Message(id: '3', time: time, senderName: 'Ben')), 'Ben');
  });
}
