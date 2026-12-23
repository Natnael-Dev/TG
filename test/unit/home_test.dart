import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tg/data/models.dart';
import 'package:tg/screens/calls/call_screen.dart';
import 'package:tg/screens/calls/calls_screen.dart';
import 'package:tg/screens/chat/chat_screen.dart';
import 'package:tg/screens/compose/new_message_screen.dart';
import 'package:tg/screens/contacts/add_contact_screen.dart';
import 'package:tg/screens/contacts/contact_widgets.dart';
import 'package:tg/screens/home/chat_list.dart';
import 'package:tg/screens/home/home_screen.dart';
import 'package:tg/screens/search/search_screen.dart';

import '../golden/support.dart';

Future<void> settle(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(milliseconds: 600));
  await t.pump(const Duration(milliseconds: 600));
}

void main() {
  test('phone validation', () {
    expect(validatePhone('', []), isNotNull);
    expect(validatePhone('12ab567890', []), isNotNull);
    expect(validatePhone('123', []), isNotNull);
    expect(validatePhone('+1 (555) 0101', ['+1 555 0101']), contains('already'));
    expect(validatePhone('+44 20 7946 0958', []), isNull);
  });

  test('contact sorting', () {
    final list = testStore().contacts;
    expect(sortedContacts(list, byName: true).first.name, 'Alice Morgan');
    expect(sortedContacts(list, byName: false).map((c) => c.id).toList(), ['c1', 'c4', 'c2', 'c6', 'c3', 'c5']);
  });

  testWidgets('badge counts unmuted unread chats and tabs switch', (t) async {
    await pumpScreen(t, const HomeScreen());
    final badge = find.byKey(const ValueKey('tab-badge'));
    expect(find.descendant(of: badge, matching: find.text('1')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('tab-Contacts')));
    await settle(t);
    expect(find.text('Invite Friends'), findsOneWidget);
    expect(find.byKey(const ValueKey('add-contact')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('tab-Calls')));
    await settle(t);
    expect(find.byTooltip('New call'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('tab-Chats')));
    await settle(t);
    expect(find.text('Weekend Hikers'), findsOneWidget);
  });

  testWidgets('drawer switches tabs and night mode; search field opens search', (t) async {
    final store = testStore();
    await pumpScreen(t, const HomeScreen(), store: store);
    await t.tap(find.byTooltip('Toggle night mode'));
    expect(store.themeMode, ThemeMode.dark);
    await t.tap(find.byTooltip('Open menu'));
    await settle(t);
    await t.tap(find.text('Calls').last);
    await settle(t);
    expect(find.byTooltip('New call'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('tab-Chats')));
    await settle(t);
    await t.tap(find.byTooltip('Open menu'));
    await settle(t);
    await t.tap(find.text('New Group'));
    await settle(t);
    expect(find.byType(NewGroupScreen), findsOneWidget);
    await t.binding.handlePopRoute();
    await settle(t);
    await t.tap(find.byKey(const ValueKey('search-field')));
    await settle(t);
    expect(find.byType(SearchScreen), findsOneWidget);
  });

  testWidgets('folder tabs filter the list', (t) async {
    await pumpScreen(t, const HomeScreen());
    await t.ensureVisible(find.byKey(const ValueKey('folder-channels')));
    await t.tap(find.byKey(const ValueKey('folder-channels')));
    await settle(t);
    expect(find.text('Daily Science'), findsOneWidget);
    expect(find.text('Alice Morgan'), findsNothing);
    expect(find.byKey(const ValueKey('archive-row')), findsNothing);
  });

  testWidgets('swipe archives and undo restores', (t) async {
    final store = testStore();
    await pumpScreen(t, const HomeScreen(), store: store);
    await t.drag(find.text('Weekend Hikers'), const Offset(-360, 0));
    await settle(t);
    expect(store.chat('g1')!.archived, isTrue);
    await settle(t);
    await t.tap(find.text('Undo'));
    await settle(t);
    expect(store.chat('g1')!.archived, isFalse);
    expect(find.text('Weekend Hikers'), findsOneWidget);
  });

  testWidgets('selection pins, mutes, marks read and deletes', (t) async {
    final store = testStore();
    await pumpScreen(t, const HomeScreen(), store: store);
    Future<void> act(String tooltip) async {
      await t.longPress(find.text('Ben Carter').first);
      await settle(t);
      await t.tap(find.byTooltip(tooltip));
      await settle(t);
    }

    await act('Pin');
    expect(store.chat('h2')!.pinned, isTrue);
    await act('Mute');
    expect(store.chat('h2')!.muted, isTrue);
    await act('Mark as unread');
    expect(store.chat('h2')!.unread, 1);
    await act('Mark as read');
    expect(store.chat('h2')!.unread, 0);
    await act('Delete');
    await t.tap(find.text('Delete').last);
    await settle(t);
    expect(store.chat('h2'), isNull);
  });

  testWidgets('archive screen unarchives, then shows empty state', (t) async {
    final store = testStore();
    await pumpScreen(t, const ArchiveScreen(), store: store);
    await t.longPress(find.text('Farid Haddad'));
    await settle(t);
    await t.tap(find.byTooltip('Unarchive'));
    await settle(t);
    expect(store.chat('h5')!.archived, isFalse);
    expect(find.text('No archived chats'), findsOneWidget);
  });

  testWidgets('search finds message text and reports no results', (t) async {
    await pumpScreen(t, const SearchScreen());
    await t.enterText(find.byType(TextField), 'ridge');
    await settle(t);
    expect(find.text('No results'), findsOneWidget); // poll options are not message text
    await t.enterText(find.byType(TextField), 'drive four');
    await settle(t);
    expect(find.text('Messages'), findsOneWidget);
    await t.tap(find.text('Weekend Hikers'));
    await settle(t);
    expect(t.widget<ChatScreen>(find.byType(ChatScreen)).chatId, 'g1');
  });

  testWidgets('add contact validates then saves', (t) async {
    final store = testStore();
    await pumpScreen(t, const AddContactScreen(), store: store);
    await t.tap(find.byTooltip('Save'));
    await settle(t);
    expect(find.text('Enter a first name'), findsOneWidget);
    expect(find.text('Enter a phone number'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('first-name')), 'Gina');
    await t.enterText(find.byKey(const ValueKey('phone')), '+1 555 0199');
    await t.tap(find.byTooltip('Save'));
    await settle(t);
    expect(store.contacts.last.name, 'Gina');
  });

  testWidgets('new group needs a member and a name', (t) async {
    final store = testStore();
    await pumpScreen(t, const NewGroupScreen(), store: store);
    await t.tap(find.byTooltip('Next'));
    await settle(t);
    expect(find.text('Select at least one member'), findsOneWidget);
    await t.tap(find.text('Alice Morgan'));
    await settle(t);
    await t.tap(find.byTooltip('Next'));
    await settle(t);
    await t.tap(find.byTooltip('Create group'));
    await settle(t);
    expect(find.text('Enter a group name'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('group-name')), 'Climbers');
    await t.tap(find.byTooltip('Create group'));
    await settle(t);
    final chat = store.chats.last;
    expect((chat.title, chat.kind, chat.memberCount), ('Climbers', ChatKind.group, 2));
    expect(find.byType(ChatScreen), findsOneWidget);
  });

  testWidgets('new channel needs a name; subscribers are optional', (t) async {
    final store = testStore();
    await pumpScreen(t, const NewChannelScreen(), store: store);
    await t.tap(find.byTooltip('Next'));
    await settle(t);
    expect(find.text('Enter a channel name'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('channel-name')), 'News');
    await t.tap(find.byTooltip('Next'));
    await settle(t);
    await t.tap(find.byTooltip('Create channel'));
    await settle(t);
    expect((store.chats.last.title, store.chats.last.kind), ('News', ChatKind.channel));
  });

  testWidgets('call rings, connects, times and records once', (t) async {
    final store = testStore();
    await pumpScreen(t, const CallsScreen(), store: store);
    await t.tap(find.byTooltip('Call Alice Morgan'));
    await settle(t);
    expect(find.text('Ringing…'), findsOneWidget);
    await t.pump(CallScreen.ringing);
    await t.pump(const Duration(seconds: 2));
    expect(find.textContaining(RegExp(r'^0:0[1-9]$')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('call-Mute')));
    await t.tap(find.byKey(const ValueKey('call-Speaker')));
    await t.pump();
    expect(find.byIcon(Icons.mic_off), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('call-End')));
    await settle(t);
    expect(find.byType(CallScreen), findsNothing);
    expect(store.calls.length, 4);
    expect((store.calls.first.contactId, store.calls.first.outgoing), ('c1', true));
  });

  testWidgets('system back ends the call and records it', (t) async {
    final store = testStore();
    await pumpScreen(t, const CallsScreen(), store: store);
    await t.tap(find.byTooltip('Call Alice Morgan'));
    await settle(t);
    await t.binding.handlePopRoute();
    await settle(t);
    expect(find.byType(CallScreen), findsNothing);
    expect(store.calls.length, 4);
  });

  testWidgets('clearing calls shows the empty state', (t) async {
    await pumpScreen(t, const CallsScreen());
    await t.tap(find.byTooltip('Clear call history'));
    await settle(t);
    await t.tap(find.text('Clear'));
    await settle(t);
    expect(find.text('No calls yet'), findsOneWidget);
  });
}
