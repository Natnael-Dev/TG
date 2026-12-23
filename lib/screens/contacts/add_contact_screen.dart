import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../chat/chat_screen.dart';
import '../pickers.dart';

String _digits(String s) => s.replaceAll(RegExp(r'\D'), '');

/// Returns an error message, or null when the phone number is acceptable.
String? validatePhone(String value, Iterable<String> existing) {
  final v = value.trim();
  if (v.isEmpty) return 'Enter a phone number';
  final d = _digits(v);
  if (!RegExp(r'^\+?[\d\s()-]+$').hasMatch(v) || d.length < 7 || d.length > 15) {
    return 'Enter a valid phone number';
  }
  if (existing.any((p) => _digits(p) == d)) return 'This number is already in your contacts';
  return null;
}

class AddContactScreen extends StatefulWidget {
  const AddContactScreen({super.key});
  @override
  State<AddContactScreen> createState() => _AddContactScreenState();
}

class _AddContactScreenState extends State<AddContactScreen> {
  final _form = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _phone = TextEditingController();
  String? _photo;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final name = '${_first.text.trim()} ${_last.text.trim()}'.trim();
    final store = context.store;
    final person = store.addContact(name, _phone.text.trim());
    if (_photo != null) store.saveContact(person..photo = _photo);
    final navigator = Navigator.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('$name added to contacts'),
        behavior: SnackBarBehavior.floating,
        persist: false,
        action: SnackBarAction(
          label: 'Message',
          onPressed: () {
            if (store.contact(person.id) == null) return;
            final chat = store.chatWithContact(person.id);
            navigator.push(MaterialPageRoute<void>(builder: (_) => ChatScreen(chatId: chat.id)));
          },
        ),
      ));
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('New Contact'), actions: [
          IconButton(tooltip: 'Save', icon: const Icon(Icons.check), onPressed: _save),
        ]),
        body: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.all(20), children: [
            PhotoField(
                name: '${_first.text} ${_last.text}',
                photo: _photo,
                onChanged: (v) => setState(() => _photo = v)),
            TextFormField(
              key: const ValueKey('first-name'),
              controller: _first,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              inputFormatters: [LengthLimitingTextInputFormatter(64)],
              decoration: const InputDecoration(labelText: 'First name (required)', border: OutlineInputBorder()),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Enter a first name' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const ValueKey('last-name'),
              controller: _last,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              inputFormatters: [LengthLimitingTextInputFormatter(64)],
              decoration: const InputDecoration(labelText: 'Last name (optional)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const ValueKey('phone'),
              controller: _phone,
              keyboardType: TextInputType.phone,
              onFieldSubmitted: (_) => _save(),
              decoration: const InputDecoration(
                  labelText: 'Phone number (optional)', hintText: '+1 555 0100', border: OutlineInputBorder()),
              validator: (v) => (v ?? '').trim().isEmpty
                  ? null
                  : validatePhone(v!, context.store.contacts.map((c) => c.phone)),
            ),
            const SizedBox(height: 16),
            Text('The contact is saved on this device only.',
                style: TextStyle(fontSize: 14, color: context.tg.secondaryText)),
          ]),
        ),
      );
}
