import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tg/data/models.dart';
import 'package:tg/data/store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime(2026, 6, 15, 14, 30);
  AppStore make([SharedPreferences? prefs]) =>
      AppStore(prefs: prefs, clock: () => now, simulate: false);

  test('pinned chats sort first and archived chats are separate', () {
    final s = make();
    final list = s.visibleChats();
    expect(list.take(2).every((c) => c.pinned), isTrue);
    expect(list.any((c) => c.archived), isFalse);
    expect(s.visibleChats(archived: true).single.id, 'h5');
  });

  test('sending clears the draft and reacting toggles', () {
    final s = make();
    s.setDraft('h3', 'hello');
    final m = s.send('h3', 'hello');
    expect(s.chat('h3')!.draft, isEmpty);
    expect(m.status, MessageStatus.sending);
    s.react('h3', m.id, '👍');
    expect(m.reactions, {'👍': 1});
    s.react('h3', m.id, '👍');
    expect(m.reactions, isEmpty);
  });

  test('a poll accepts one vote', () {
    final s = make();
    final poll = s.chat('g1')!.messages.firstWhere((m) => m.type == MessageType.poll);
    s.vote('g1', poll.id, 0);
    s.vote('g1', poll.id, 1);
    expect(poll.votes, [7, 9, 2]);
  });

  test('state survives a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    make(prefs)
      ..signIn('+1 555 0199')
      ..send('h1', 'persist me');
    final restored = make(prefs);
    expect(restored.signedIn, isTrue);
    expect(restored.chat('h1')!.messages.last.text, 'persist me');
  });

  test('corrupt saved state falls back to demo data', () async {
    SharedPreferences.setMockInitialValues({'tg.state.v1': '{broken'});
    final s = make(await SharedPreferences.getInstance());
    expect(s.chats, isNotEmpty);
    expect(s.signedIn, isFalse);
  });
}
