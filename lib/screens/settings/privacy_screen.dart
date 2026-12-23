import 'package:flutter/material.dart';

import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import 'passcode.dart';
import 'settings_common.dart';

const privacyAudiences = ['Everybody', 'My Contacts', 'Nobody'];

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    const rules = ['Phone Number', 'Last Seen & Online', 'Profile Photos', 'Calls', 'Forwarded Messages', 'Groups & Channels'];
    return SettingsPage(title: 'Privacy and Security', children: [
      const SectionHeader('Security'),
      SettingsRow(
        icon: Icons.block,
        title: 'Blocked Users',
        value: '${store.blocked.length}',
        onTap: () => push(context, const BlockedUsersScreen()),
      ),
      SettingsRow(
        icon: Icons.lock_outline,
        title: 'Passcode Lock',
        value: passcodeEnabled(store) ? 'On' : 'Off',
        onTap: () => push(context, const PasscodeSettingsScreen()),
      ),
      SettingsRow(
        icon: Icons.password,
        title: 'Two-Step Verification',
        onTap: () => explain(context, 'Two-Step Verification',
            'A cloud password needs a real account server, so it is not available in this demo.'),
      ),
      const SectionGap(),
      const SectionHeader('Privacy'),
      for (final r in rules)
        SettingsRow(
          title: r,
          value: choiceOf(store, 'privacy.$r', privacyAudiences),
          onTap: () => pickChoice(context, r, 'privacy.$r', privacyAudiences),
        ),
      const SectionGap(note: 'Your choices are saved on this device only. There is no server, so they are not enforced for anyone.'),
    ]);
  }
}

class BlockedUsersScreen extends StatelessWidget {
  const BlockedUsersScreen({super.key});

  Future<void> _add(BuildContext context) async {
    final store = context.store;
    final candidates = store.contacts.where((c) => !store.blocked.contains(c.id)).toList();
    final id = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          const SectionHeader('Block a contact'),
          for (final c in candidates)
            ListTile(
              leading: Avatar(id: c.id, name: c.name, size: 40),
              title: Text(c.name),
              onTap: () => Navigator.pop(ctx, c.id),
            ),
          if (candidates.isEmpty) const ListTile(title: Text('All contacts are already blocked')),
        ]),
      ),
    );
    if (id != null) store.setBlocked(id, true);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    return SettingsPage(title: 'Blocked Users', children: [
      SettingsRow(icon: Icons.person_add_alt_1, color: context.tg.accent, title: 'Block user', onTap: () => _add(context)),
      const SectionGap(note: 'Blocked contacts get no simulated replies from your messages to them.'),
      if (store.blocked.isEmpty)
        const Padding(padding: EdgeInsets.only(top: 80), child: EmptyState(icon: Icons.block, title: 'No blocked users')),
      for (final id in store.blocked)
        ListTile(
          leading: Avatar(id: id, name: store.contact(id)?.name ?? 'Unknown', size: 42),
          title: Text(store.contact(id)?.name ?? 'Unknown user'),
          subtitle: Text(store.contact(id)?.phone ?? ''),
          trailing: TextButton(onPressed: () => store.setBlocked(id, false), child: const Text('Unblock')),
        ),
    ]);
  }
}
