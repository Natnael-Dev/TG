import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tg/screens/auth/auth_flow.dart';
import 'package:tg/screens/auth/countries.dart';
import 'package:tg/screens/profile/chat_info_screen.dart';
import 'package:tg/screens/profile/edit_chat_screen.dart';
import 'package:tg/screens/profile/my_profile_screen.dart';
import 'package:tg/screens/settings/chat_folders_screen.dart';
import 'package:tg/screens/settings/chat_settings_screen.dart';
import 'package:tg/screens/settings/general_screens.dart';
import 'package:tg/screens/settings/passcode.dart';
import 'package:tg/screens/settings/privacy_screen.dart';
import 'package:tg/screens/settings/settings_screen.dart';
import 'package:tg/screens/settings/simulator_screen.dart';

import 'support.dart';

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadFonts);

  final screens = <String, Widget Function()>{
    'auth_welcome': () => const AuthFlow(),
    'auth_phone': () => const PhoneScreen(),
    'auth_code': () => const CodeScreen(phone: '+1 5550100123'),
    'auth_name': () => const NameScreen(phone: '+1 5550100123'),
    'auth_countries': () => const CountryPickerScreen(),
    'settings': () => const SettingsScreen(),
    'settings_chat': () => const ChatSettingsScreen(),
    'settings_privacy': () => const PrivacyScreen(),
    'settings_notifications': () => const NotificationsScreen(),
    'settings_data': () => const DataStorageScreen(),
    'settings_devices': () => const DevicesScreen(),
    'settings_folders': () => const ChatFoldersScreen(),
    'settings_power': () => const PowerSavingScreen(),
    'settings_passcode_lock': () => const PasscodeLockScreen(),
    'profile_me': () => const MyProfileScreen(),
    'profile_edit': () => const EditProfileScreen(),
    'info_private': () => const ChatInfoScreen(chatId: 'h1'),
    'info_group': () => const ChatInfoScreen(chatId: 'g1'),
    'info_channel': () => const ChatInfoScreen(chatId: 'ch1'),
    'info_bot': () => const ChatInfoScreen(chatId: 'b1'),
    'info_saved': () => const ChatInfoScreen(chatId: 'saved'),
    'settings_simulator': () => const SimulatorScreen(),
    'profile_contact_edit': () => const EditProfileScreen(contactId: 'c2'),
    'chat_edit_private': () => const EditChatScreen(chatId: 'h1'),
    'chat_edit_group': () => const EditChatScreen(chatId: 'g1'),
  };

  for (final b in Brightness.values) {
    for (final e in screens.entries) {
      testWidgets('${e.key} ${b.name}', (tester) async {
        await pumpScreen(tester, e.value(), brightness: b);
        await tester.pumpAndSettle();
        await snapshot('${e.key}_${b.name}');
      });
    }
  }

  testWidgets('sign-in walks through phone, code and name', (tester) async {
    final store = testStore()..signedIn = false;
    await pumpScreen(tester, const AuthFlow(), store: store);
    await tapText(tester, 'Start Messaging');
    await tapText(tester, 'Continue');
    expect(find.text('Enter your phone number'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '5550100123');
    await tapText(tester, 'Continue');
    await tapText(tester, 'Yes');
    await tester.enterText(find.byType(TextField), '12345');
    await tester.pumpAndSettle();
    await tapText(tester, 'Finish');
    expect(store.signedIn, isFalse);
    await tester.enterText(find.byType(TextField).first, 'Ada');
    await tapText(tester, 'Finish');
    expect(store.signedIn, isTrue);
    expect(store.me.name, 'Ada');
    expect(store.me.phone, '+1 5550100123');
  });

  testWidgets('country search', (tester) async {
    await pumpScreen(tester, const CountryPickerScreen());
    await tester.tap(find.byTooltip('Search countries'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '251');
    await tester.pump();
    expect(find.text('Ethiopia'), findsOneWidget);
    expect(find.text('France'), findsNothing);
  });

  testWidgets('every settings row opens its screen', (tester) async {
    await pumpScreen(tester, const SettingsScreen());
    for (final row in [
      'Devices', 'Chat Folders', 'Notifications and Sounds', 'Privacy and Security',
      'Data and Storage', 'Chat Settings', 'Power Saving', 'Language', 'Simulator', 'Help',
    ]) {
      await tapText(tester, row);
      expect(find.widgetWithText(AppBar, row), findsOneWidget, reason: row);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('log out asks first', (tester) async {
    final store = testStore();
    await pumpScreen(tester, const SettingsScreen(), store: store);
    await tester.scrollUntilVisible(find.text('Log Out'), 200, scrollable: find.byType(Scrollable).first);
    await tapText(tester, 'Log Out');
    await tapText(tester, 'Cancel');
    expect(store.signedIn, isTrue);
    await tapText(tester, 'Log Out');
    await tester.tap(find.widgetWithText(TextButton, 'Log Out'));
    await tester.pumpAndSettle();
    expect(store.signedIn, isFalse);
  });

  testWidgets('theme, text size and passcode persist in the store', (tester) async {
    final store = testStore();
    await pumpScreen(tester, const ChatSettingsScreen(), store: store);
    await tester.drag(find.byType(Slider), const Offset(300, 0));
    expect(store.textSize, greaterThan(20));
    await tapText(tester, 'Night');
    expect(store.themeMode, ThemeMode.dark);

    await pumpScreen(tester, const PasscodeSettingsScreen(), store: store);
    await tapText(tester, 'Passcode Lock');
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    for (var i = 0; i < 2; i++) {
      for (final d in ['1', '2', '3', '4']) {
        await tapText(tester, d);
      }
    }
    expect(passcodeOf(store), '1234');
    await tapText(tester, 'Lock now');
    for (final d in ['9', '9', '9', '9']) {
      await tapText(tester, d);
    }
    expect(find.text('Wrong passcode'), findsOneWidget);
    for (final d in ['1', '2', '3', '4']) {
      await tapText(tester, d);
    }
    expect(find.text('Lock now'), findsOneWidget);
  });

  testWidgets('editing the profile validates then saves', (tester) async {
    final store = testStore();
    await pumpScreen(tester, const MyProfileScreen(), store: store);
    await tester.tap(find.byTooltip('Edit profile'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '');
    await tester.enterText(fields.at(1), 'ab');
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your name'), findsOneWidget);
    expect(find.text('Usernames need at least 5 characters'), findsOneWidget);
    await tester.enterText(fields.at(0), 'Ada Lovelace');
    await tester.enterText(fields.at(1), 'ada_l');
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();
    expect(store.me.name, 'Ada Lovelace');
    expect(store.me.username, 'ada_l');
  });

  testWidgets('chat info: mute, block, tabs', (tester) async {
    final store = testStore();
    await pumpScreen(tester, const ChatInfoScreen(chatId: 'h1'), store: store);
    await tapText(tester, 'Mute');
    expect(store.chat('h1')!.muted, isTrue);
    await tapText(tester, 'Block user');
    await tester.tap(find.widgetWithText(TextButton, 'Block'));
    await tester.pumpAndSettle();
    expect(store.blocked, contains('c1'));
    await tapText(tester, 'Unblock user');
    expect(store.blocked, isEmpty);
    await tapText(tester, 'Files');
    expect(find.text('No files yet'), findsOneWidget);
  });

  testWidgets('leaving a group confirms and returns to the root', (tester) async {
    final store = testStore();
    await pumpScreen(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ChatInfoScreen(chatId: 'g1'))),
            child: const Text('open'),
          ),
        ),
      ),
      store: store,
    );
    await tapText(tester, 'open');
    await tapText(tester, 'Leave group');
    await tester.tap(find.widgetWithText(TextButton, 'Leave'));
    await tester.pumpAndSettle();
    expect(store.chat('g1'), isNull);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('wallpaper swatches, sounds and clear all chats', (tester) async {
    final store = testStore();
    await pumpScreen(tester, const ChatSettingsScreen(), store: store);
    await tapText(tester, 'Lavender');
    expect(store.wallpaper, 0xFFE9E2F4);
    await tapText(tester, 'Default');
    expect(store.wallpaper, isNull);

    await pumpScreen(tester, const NotificationsScreen(), store: store);
    await tapText(tester, 'Sounds');
    expect(store.toggle('notify.sounds', fallback: false), isTrue);

    await pumpScreen(tester, const DataStorageScreen(), store: store);
    await tapText(tester, 'Clear All Chats');
    await tapText(tester, 'Cancel');
    expect(store.chat('h1')!.messages, isNotEmpty);
    await tapText(tester, 'Clear All Chats');
    await tapText(tester, 'Clear All');
    expect(store.chats.every((c) => c.messages.isEmpty), isTrue);
  });

  testWidgets('settings header opens my profile and has no back button', (tester) async {
    await pumpScreen(tester, const SettingsScreen());
    expect(find.byType(BackButton), findsNothing);
    await tapText(tester, 'You');
    expect(find.byType(MyProfileScreen), findsOneWidget);
  });
}
