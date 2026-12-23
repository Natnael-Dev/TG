import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tg/data/models.dart';
import 'package:tg/data/store.dart';
import 'package:tg/screens/auth/auth_flow.dart';
import 'package:tg/screens/auth/countries.dart';
import 'package:tg/screens/profile/my_profile_screen.dart';
import 'package:tg/screens/settings/chat_folders_screen.dart';
import 'package:tg/screens/settings/passcode.dart';
import 'package:tg/screens/settings/settings_common.dart';

void main() {
  test('phone validation follows the country length', () {
    final us = countries.firstWhere((c) => c.name == 'United States');
    expect(validatePhone(us, ''), isNotNull);
    expect(validatePhone(us, '555'), contains('short'));
    expect(validatePhone(us, '55501001234'), contains('long'));
    expect(validatePhone(us, '5550100123'), isNull);
  });

  test('countries are listed alphabetically', () {
    final names = [for (final c in countries) c.name];
    expect(names, [...names]..sort());
  });

  test('name and username validation', () {
    expect(validateName('  '), isNotNull);
    expect(validateName('Ada'), isNull);
    expect(validateUsername(''), isNull);
    expect(validateUsername('abc'), isNotNull);
    expect(validateUsername('1abcde'), isNotNull);
    expect(validateUsername('ab cde'), isNotNull);
    expect(validateUsername('abcde_'), isNotNull);
    expect(validateUsername('AliceM', taken: ['alicem']), isNotNull);
    expect(validateUsername('ada_99'), isNull);
  });

  test('choices, folders and passcode survive a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = AppStore(prefs: prefs, simulate: false);
    const options = ['Everybody', 'Nobody'];
    setChoice(store, 'privacy.x', 'Nobody');
    saveFolder(store, 'Work', {ChatKind.group});
    store.setToggle('passcode=1234', true);

    final restored = AppStore(prefs: prefs, simulate: false);
    expect(choiceOf(restored, 'privacy.x', options), 'Nobody');
    expect(chatFolders(restored), ['Work']);
    expect(folderChats(restored, 'Work').every((c) => c.kind == ChatKind.group), isTrue);
    expect(folderChats(restored, 'Work'), isNotEmpty);
    expect(passcodeOf(restored), '1234');

    saveFolder(restored, 'Office', {ChatKind.channel}, oldName: 'Work');
    expect(chatFolders(restored), ['Office']);
    clearPasscode(restored);
    expect(passcodeEnabled(restored), isFalse);
  });
}
