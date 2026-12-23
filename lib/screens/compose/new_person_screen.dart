import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../chat/chat_screen.dart';
import '../pickers.dart';
import '../profile/my_profile_screen.dart';

/// Invents a person and opens a new chat with them in one step.
class NewPersonScreen extends StatefulWidget {
  const NewPersonScreen({super.key});
  @override
  State<NewPersonScreen> createState() => _NewPersonScreenState();
}

class _NewPersonScreenState extends State<NewPersonScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _phone = TextEditingController();
  String? _photo;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _create() {
    if (!_form.currentState!.validate()) return;
    final chat = context.store.createPerson(_name.text.trim(),
        username: _username.text.trim(), phone: _phone.text.trim(), photo: _photo);
    Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => ChatScreen(chatId: chat.id)), (r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    return Scaffold(
      appBar: AppBar(title: const Text('New Chat')),
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        tooltip: 'Create chat',
        shape: const CircleBorder(),
        backgroundColor: context.tg.accent,
        foregroundColor: Colors.white,
        onPressed: _create,
        child: const Icon(Icons.check),
      ),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(20), children: [
          PhotoField(name: _name.text, photo: _photo, onChanged: (v) => setState(() => _photo = v)),
          TextFormField(
            key: const ValueKey('person-name'),
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            inputFormatters: [LengthLimitingTextInputFormatter(64)],
            decoration: const InputDecoration(labelText: 'Name', border: OutlineInputBorder()),
            validator: (v) => validateName(v ?? ''),
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const ValueKey('person-username'),
            controller: _username,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
                labelText: 'Username (optional)', errorMaxLines: 2, border: OutlineInputBorder()),
            validator: (v) =>
                validateUsername((v ?? '').trim(), taken: store.contacts.map((c) => c.username)),
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const ValueKey('person-phone'),
            controller: _phone,
            keyboardType: TextInputType.phone,
            onFieldSubmitted: (_) => _create(),
            decoration: const InputDecoration(labelText: 'Phone (optional)', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          Text('Status, bio and more can be changed from the chat’s profile.',
              style: TextStyle(fontSize: 14, color: context.tg.secondaryText)),
        ]),
      ),
    );
  }
}
