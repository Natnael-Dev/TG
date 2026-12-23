import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/format.dart';
import '../pickers.dart';
import 'profile_header.dart';
import 'quick_edit.dart';

class MyProfileScreen extends StatelessWidget {
  const MyProfileScreen({super.key});

  void _copy(BuildContext context, String text, String what) {
    Clipboard.setData(ClipboardData(text: text));
    toast(context, '$what copied');
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final me = store.me;
    void edit() => push(context, const EditProfileScreen());
    void quick([QuickField? focus]) => showQuickEditPerson(context, me.id, focus: focus);
    Widget info(String value, String label, VoidCallback onTap, {String? copy}) => SettingsRow(
          title: value,
          subtitle: label,
          onTap: onTap,
          onLongPress: copy == null || copy.isEmpty ? null : () => _copy(context, copy, label),
          trailing: Icon(Icons.edit_outlined, size: 18, color: context.tg.secondaryText),
        );
    Future<void> ask(String title, String initial, void Function(String) save,
        {TextInputType? keyboard, int? maxLength}) async {
      final text = await askText(context,
          title: title, initial: initial, keyboard: keyboard, maxLength: maxLength, action: 'Save');
      if (text == null) return;
      save(text.trim());
      store.saveContact(me);
    }

    void setPhoto(String? photo) {
      me.photo = photo;
      store.saveContact(me);
    }

    return Scaffold(
      body: CustomScrollView(slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: ProfileHeader(
            id: me.id,
            name: me.name,
            premium: me.premium,
            subtitle: myPresenceText(me, store.clock()),
            topPadding: MediaQuery.paddingOf(context).top,
            onAvatarTap: quick,
            actions: [IconButton(tooltip: 'Edit profile', icon: const Icon(Icons.edit_outlined), onPressed: edit)],
          ),
        ),
        SliverList.list(children: [
          const SectionGap(),
          const SectionHeader('Account'),
          info(me.name, 'Name', () => quick(QuickField.name), copy: me.name),
          info(me.username.isEmpty ? 'None' : '@${me.username}', 'Username', () => quick(QuickField.username),
              copy: me.username.isEmpty ? null : '@${me.username}'),
          info(me.phone.isEmpty ? 'None' : me.phone, 'Phone',
              () => ask('Phone', me.phone, (v) => me.phone = v, keyboard: TextInputType.phone),
              copy: me.phone),
          info(me.bio.isEmpty ? 'Add a few words about yourself' : me.bio, 'Bio',
              () => ask('Bio', me.bio, (v) => me.bio = v, maxLength: maxBioLength),
              copy: me.bio),
          info(myPresenceText(me, store.clock()), 'Online status', quick),
          const SectionGap(),
          SettingsRow(
            icon: Icons.add_a_photo_outlined,
            color: context.tg.accent,
            title: 'Set Profile Photo',
            onTap: () async {
              final photo = await pickImage(context);
              if (photo != null) setPhoto(photo);
            },
          ),
          if (me.photo != null)
            SettingsRow(
              icon: Icons.delete_outline,
              color: context.tg.destructive,
              title: 'Remove Profile Photo',
              onTap: () => setPhoto(null),
            ),
          const SectionGap(note: 'Your profile is stored only on this device.'),
          const SizedBox(height: 400),
        ]),
      ]),
    );
  }
}

/// The local user counts as online until a status is chosen for them.
bool isStatusUnset(Contact me) => me.presence == Presence.lastSeen && me.lastSeen == null;

String myPresenceText(Contact me, DateTime now) => isStatusUnset(me) ? 'online' : presenceText(me, now);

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

/// Profile editor for the local user, or for any contact with [contactId].
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, this.contactId});
  final String? contactId;
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _bio = TextEditingController();
  final _phone = TextEditingController();

  Contact? _person;
  String? _photo;
  Presence _presence = Presence.recently;
  DateTime? _lastSeen;
  bool _premium = false;

  /// The verified tick belongs to the private chat; null when there is none.
  bool? _verified;

  bool get _isMe => _person!.id == context.store.me.id;

  /// The form as it was opened, to notice edits that leaving would lose.
  late final List<Object?> _initial;

  List<Object?> get _values =>
      [_name.text, _username.text, _bio.text, _phone.text, _photo, _presence, _lastSeen, _premium, _verified];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_person != null) return;
    final store = context.store;
    final id = widget.contactId;
    final p = id == null || id == store.me.id ? store.me : store.contact(id);
    if (p == null) return;
    _person = p;
    _name.text = p.name;
    _username.text = p.username;
    _bio.text = p.bio;
    _phone.text = p.phone;
    _photo = p.photo;
    _presence = p.id == store.me.id && isStatusUnset(p) ? Presence.online : p.presence;
    _lastSeen = p.lastSeen;
    _premium = p.premium;
    _verified = store.chats.where((c) => c.contactId == p.id).firstOrNull?.verified;
    _initial = _values;
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _bio.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final store = context.store;
    final previousName = _person!.name;
    final p = _person!
      ..name = _name.text.trim()
      ..username = _username.text.trim()
      ..bio = _bio.text.trim()
      ..phone = _phone.text.trim()
      ..photo = _photo
      ..presence = _presence
      ..lastSeen = _lastSeen
      ..premium = _premium;
    // Deleted while this screen was open: do not bring the contact back.
    if (!_isMe && !store.contacts.contains(p)) return Navigator.pop(context);
    if (_verified != null) {
      for (final c in store.chats.where((c) => c.contactId == p.id)) {
        c.verified = _verified!;
      }
    }
    store.saveContact(p, previousName: previousName);
    Navigator.pop(context);
  }

  Future<void> _pickLastSeen() async {
    final picked = await pickDateTime(context, _lastSeen ?? context.store.clock());
    if (picked != null && mounted) {
      setState(() {
        _lastSeen = picked;
        _presence = Presence.lastSeen;
      });
    }
  }

  Widget _status(Presence p, String label) => SettingsRow(
        title: label,
        onTap: () {
          if (p == Presence.lastSeen) {
            _pickLastSeen();
          } else {
            setState(() => _presence = p);
          }
        },
        subtitle: p == Presence.lastSeen && _presence == p && _lastSeen != null
            ? dateTimeLabel(_lastSeen!)
            : null,
        trailing: Icon(_presence == p ? Icons.radio_button_checked : Icons.radio_button_off,
            color: _presence == p ? context.tg.accent : context.tg.secondaryText),
      );

  Widget _field(TextEditingController c, String label,
          {String? Function(String)? validator, int? maxLength, TextInputType? keyboard}) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 21, vertical: 4),
        child: TextFormField(
          controller: c,
          maxLength: maxLength,
          keyboardType: keyboard,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: validator == null ? null : (v) => validator(v!.trim()),
          decoration: InputDecoration(labelText: label, errorMaxLines: 2),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final person = _person;
    if (person == null) {
      return Scaffold(
          appBar: AppBar(),
          body: const EmptyState(icon: Icons.person_off_outlined, title: 'This contact was deleted'));
    }
    return UnsavedGuard(
      dirty: !listEquals(_initial, _values),
      onSave: _save,
      child: Scaffold(
      appBar: AppBar(
        title: Text(_isMe ? 'Edit Profile' : 'Edit Contact'),
        actions: [IconButton(tooltip: 'Save', icon: const Icon(Icons.check), onPressed: _save)],
      ),
      body: Form(
        key: _form,
        onChanged: () => setState(() {}),
        // Not a lazy list: every field has to exist to be validated.
        child: SingleChildScrollView(
          padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            PhotoField(
                id: person.id,
                name: _name.text,
                photo: _photo,
                onChanged: (v) => setState(() => _photo = v)),
            const SectionHeader('Name'),
            _field(_name, 'Name', validator: validateName),
            const SectionGap(),
            const SectionHeader('Username'),
            _field(_username, 'Username',
                validator: (v) => v == person.username
                    ? null
                    : validateUsername(v,
                        taken: store.contacts.where((c) => c != person).map((c) => c.username))),
            const SectionGap(note: 'Optional. 5–32 characters: a–z, 0–9 and underscores.'),
            const SectionHeader('Bio'),
            _field(_bio, 'Bio', maxLength: maxBioLength),
            const SectionGap(note: 'Any details such as age, occupation or city.'),
            const SectionHeader('Phone'),
            _field(_phone, 'Phone number', keyboard: TextInputType.phone),
            const SectionGap(),
            const SectionHeader('Online status'),
            _status(Presence.online, 'Online'),
            _status(Presence.lastSeen, 'Last seen at exact time'),
            _status(Presence.recently, 'Last seen recently'),
            _status(Presence.withinWeek, 'Within a week'),
            _status(Presence.withinMonth, 'Within a month'),
            _status(Presence.longAgo, 'A long time ago'),
            const SectionGap(),
            SwitchRow(title: 'Premium', value: _premium, onChanged: (v) => setState(() => _premium = v)),
            if (_verified != null)
              SwitchRow(title: 'Verified', value: _verified!, onChanged: (v) => setState(() => _verified = v)),
          ]),
        ),
      ),
    ));
  }
}
