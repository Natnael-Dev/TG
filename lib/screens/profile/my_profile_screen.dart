import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import '../settings/settings_common.dart';
import 'profile_header.dart';

class MyProfileScreen extends StatelessWidget {
  const MyProfileScreen({super.key});

  void _copy(BuildContext context, String text, String what) {
    Clipboard.setData(ClipboardData(text: text));
    toast(context, '$what copied');
  }

  @override
  Widget build(BuildContext context) {
    final me = context.store.me;
    void edit() => push(context, const EditProfileScreen());
    Widget info(String value, String label, VoidCallback onTap) =>
        SettingsRow(title: value, subtitle: label, onTap: onTap);
    return Scaffold(
      body: CustomScrollView(slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: ProfileHeader(
            id: me.id,
            name: me.name,
            subtitle: 'online',
            topPadding: MediaQuery.paddingOf(context).top,
            actions: [IconButton(tooltip: 'Edit profile', icon: const Icon(Icons.edit_outlined), onPressed: edit)],
          ),
        ),
        SliverList.list(children: [
          const SectionGap(),
          const SectionHeader('Account'),
          info(me.phone, 'Phone', () => _copy(context, me.phone, 'Phone number')),
          info(me.username.isEmpty ? 'None' : '@${me.username}', 'Username',
              me.username.isEmpty ? edit : () => _copy(context, '@${me.username}', 'Username')),
          info(me.bio.isEmpty ? 'Add a few words about yourself' : me.bio, 'Bio', edit),
          const SectionGap(),
          SettingsRow(
            icon: Icons.add_a_photo_outlined,
            color: context.tg.accent,
            title: 'Set Profile Photo',
            onTap: () => explain(context, 'Profile photo', 'Photo upload is not available in this demo; your initials are used instead.'),
          ),
          const SectionGap(note: 'Your profile is stored only on this device.'),
          const SizedBox(height: 400),
        ]),
      ]),
    );
  }
}

String? validateName(String v) {
  if (v.trim().isEmpty) return 'Enter your name';
  if (v.trim().length > 64) return 'Name is too long';
  return null;
}

String? validateUsername(String v, {Iterable<String> taken = const []}) {
  if (v.isEmpty) return null;
  if (!RegExp(r'^[A-Za-z0-9_]+$').hasMatch(v)) return 'Use only a–z, 0–9 and underscores';
  if (v.length < 5) return 'Usernames need at least 5 characters';
  if (v.length > 32) return 'Usernames can be at most 32 characters';
  if (!RegExp(r'^[A-Za-z]').hasMatch(v)) return 'Usernames must start with a letter';
  if (v.endsWith('_') || v.contains('__')) return 'Underscores cannot be doubled or at the end';
  if (taken.any((t) => t.toLowerCase() == v.toLowerCase())) return 'This username is already taken';
  return null;
}

const maxBioLength = 70;

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  TextEditingController? _name, _username, _bio;

  @override
  void dispose() {
    _name?.dispose();
    _username?.dispose();
    _bio?.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    context.store.updateProfile(
        name: _name!.text.trim(), username: _username!.text.trim(), bio: _bio!.text.trim());
    Navigator.pop(context);
  }

  Widget _field(TextEditingController c, String label,
          {String? Function(String)? validator, int? maxLength}) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 21, vertical: 4),
        child: TextFormField(
          controller: c,
          maxLength: maxLength,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: validator == null ? null : (v) => validator(v!.trim()),
          decoration: InputDecoration(labelText: label, errorMaxLines: 2),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    _name ??= TextEditingController(text: store.me.name);
    _username ??= TextEditingController(text: store.me.username);
    _bio ??= TextEditingController(text: store.me.bio);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        actions: [IconButton(tooltip: 'Save', icon: const Icon(Icons.check), onPressed: _save)],
      ),
      body: Form(
        key: _form,
        child: ListView(children: [
          const SectionHeader('Your name'),
          _field(_name!, 'Name', validator: validateName),
          const SectionGap(),
          const SectionHeader('Username'),
          _field(_username!, 'Username',
              validator: (v) => validateUsername(v, taken: store.contacts.map((c) => c.username))),
          const SectionGap(note: 'Optional. 5–32 characters: a–z, 0–9 and underscores. Uniqueness is only checked against your demo contacts.'),
          const SectionHeader('Bio'),
          _field(_bio!, 'Bio', maxLength: maxBioLength),
          const SectionGap(note: 'Any details such as age, occupation or city.'),
        ]),
      ),
    );
  }
}
