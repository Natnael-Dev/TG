import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tg/screens/calls/call_editor.dart';
import 'package:tg/screens/calls/call_screen.dart';
import 'package:tg/screens/calls/calls_screen.dart';
import 'package:tg/screens/compose/new_message_screen.dart';
import 'package:tg/screens/compose/new_person_screen.dart';
import 'package:tg/screens/contacts/add_contact_screen.dart';
import 'package:tg/screens/contacts/contacts_screen.dart';
import 'package:tg/screens/home/chat_list.dart';
import 'package:tg/screens/home/home_screen.dart';
import 'package:tg/screens/search/search_screen.dart';

import 'support.dart';

void main() {
  setUpAll(loadFonts);

  Future<void> settle(WidgetTester t) async {
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
  }

  for (final b in Brightness.values) {
    final m = b.name;

    testWidgets('chats $m', (t) async {
      await pumpScreen(t, const HomeScreen(), brightness: b);
      await snapshot('home_chats_$m');
      await t.tap(find.byTooltip('Open menu'));
      await settle(t);
      await snapshot('home_drawer_$m');
      await t.tapAt(const Offset(380, 400));
      await settle(t);
      await t.longPress(find.text('Weekend Hikers'));
      await settle(t);
      await snapshot('home_selection_$m');
    });

    testWidgets('profile tab and quick edit $m', (t) async {
      await pumpScreen(t, const HomeScreen(), brightness: b);
      await t.tap(find.byKey(const ValueKey('tab-Profile')));
      await settle(t);
      await snapshot('home_profile_tab_$m');
      await t.tap(find.byKey(const ValueKey('tab-Chats')));
      await settle(t);
      await t.longPress(find.byKey(const ValueKey('avatar-h2')));
      await settle(t);
      await snapshot('home_quick_edit_$m');
      await pumpScreen(t, const SizedBox(), brightness: b);
      await pumpScreen(t, const HomeScreen(), brightness: b);
      await settle(t);
    });

    testWidgets('quick edit group $m', (t) async {
      await pumpScreen(t, const HomeScreen(), brightness: b);
      await t.longPress(find.byKey(const ValueKey('avatar-g1')));
      await settle(t);
      await snapshot('home_quick_edit_group_$m');
    });

    testWidgets('the bars on a 360dp phone, as in the reference $m', (t) async {
      await pumpScreen(t, const HomeScreen(), brightness: b);
      t.view.physicalSize = const Size(720, 1520);
      await t.tap(find.byKey(const ValueKey('folder-personal')));
      await settle(t);
      await snapshot('home_360_$m');
    });

    testWidgets('archive and empty folder $m', (t) async {
      await pumpScreen(t, const ArchiveScreen(), brightness: b);
      await snapshot('home_archive_$m');
      final store = testStore()..chats.clear();
      await pumpScreen(t, const HomeScreen(), store: store, brightness: b);
      await settle(t);
      await snapshot('home_empty_$m');
    });

    testWidgets('search $m', (t) async {
      await pumpScreen(t, const SearchScreen(), brightness: b);
      await snapshot('home_search_$m');
      await t.enterText(find.byType(TextField), 'ar');
      await settle(t);
      await snapshot('home_search_results_$m');
    });

    testWidgets('contacts $m', (t) async {
      await pumpScreen(t, const HomeScreen(), brightness: b);
      await t.tap(find.byKey(const ValueKey('tab-Contacts')));
      await settle(t);
      await snapshot('home_contacts_$m');
      await pumpScreen(t, const AddContactScreen(), brightness: b);
      await settle(t);
      await t.tap(find.byTooltip('Save'));
      await settle(t);
      await snapshot('home_add_contact_$m');
    });

    testWidgets('compose $m', (t) async {
      await pumpScreen(t, const NewMessageScreen(), brightness: b);
      await snapshot('home_new_message_$m');
      await t.tap(find.text('New Group'));
      await settle(t);
      await t.tap(find.text('Alice Morgan'));
      await t.tap(find.text('Ben Carter'));
      await settle(t);
      await snapshot('home_new_group_$m');
      await t.tap(find.byTooltip('Next'));
      await settle(t);
      await snapshot('home_group_details_$m');
    });

    testWidgets('channel $m', (t) async {
      await pumpScreen(t, const NewChannelScreen(), brightness: b);
      await snapshot('home_new_channel_$m');
    });

    testWidgets('simulator screens $m', (t) async {
      await pumpScreen(t, const NewPersonScreen(), brightness: b);
      await settle(t);
      await snapshot('home_new_person_$m');
      await pumpScreen(t, const CallEditorScreen(), brightness: b);
      await settle(t);
      await snapshot('home_call_editor_$m');
      await pumpScreen(t, const SimulateCallScreen(), brightness: b);
      await settle(t);
      await snapshot('home_simulate_call_$m');
      await pumpScreen(t, const CallScreen(contactId: 'c1', incoming: true), brightness: b);
      await settle(t);
      await snapshot('home_incoming_call_$m');
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('calls $m', (t) async {
      await pumpScreen(t, const CallsScreen(), brightness: b);
      await snapshot('home_calls_$m');
      await pumpScreen(t, const CallScreen(contactId: 'c1'), brightness: b);
      await settle(t);
      await t.pump(CallScreen.ringing);
      await t.pump(const Duration(seconds: 5));
      await t.pump(const Duration(seconds: 1));
      await snapshot('home_call_$m');
    });
  }

  testWidgets('contacts screen is scrollable on a small phone with large text', (t) async {
    await pumpScreen(t, const ContactsScreen());
    t.view.physicalSize = const Size(640, 1136);
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await settle(t);
    expect(t.takeException(), isNull);
    for (final w in const [HomeScreen(), CallScreen(contactId: 'c1', video: true)]) {
      await pumpScreen(t, w);
      t.view.physicalSize = const Size(640, 1136);
      await settle(t);
      expect(t.takeException(), isNull, reason: "$w");
    }
    await t.pumpWidget(const SizedBox());
  });
}
