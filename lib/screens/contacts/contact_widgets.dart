import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/format.dart';

/// Contacts ordered by name, or online first then most recently seen.
List<Contact> sortedContacts(List<Contact> contacts, {required bool byName}) {
  int name(Contact a, Contact b) => a.name.toLowerCase().compareTo(b.name.toLowerCase());
  return [...contacts]..sort((a, b) {
      if (byName) return name(a, b);
      if (a.online != b.online) return a.online ? -1 : 1;
      final at = a.lastSeen, bt = b.lastSeen;
      if (a.online || at == null || bt == null) {
        if ((at == null) != (bt == null)) return at == null ? 1 : -1;
        return name(a, b);
      }
      return bt.compareTo(at);
    });
}

class ContactRow extends StatelessWidget {
  const ContactRow(this.contact, {super.key, this.onTap, this.onLongPress, this.onAvatarLongPress, this.trailing, this.selected = false});
  final Contact contact;
  final VoidCallback? onTap, onLongPress, onAvatarLongPress;
  final Widget? trailing;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.tg;
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Row(children: [
          Stack(children: [
            GestureDetector(
              key: ValueKey('avatar-${contact.id}'),
              onLongPress: onAvatarLongPress,
              child: Avatar(id: contact.id, name: contact.name, size: 46),
            ),
            if (selected)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  decoration: BoxDecoration(
                      color: c.check, shape: BoxShape.circle, border: Border.all(color: c.background, width: 2)),
                  child: const Icon(Icons.check, size: 14, color: Colors.white),
                ),
              ),
          ]),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                  child: Text(contact.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                ),
                if (contact.premium)
                  Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Icon(Icons.star_rounded, size: 16, color: c.accent, semanticLabel: 'Premium')),
              ]),
              const SizedBox(height: 2),
              Text(presenceText(contact, context.store.clock()),
                  style: TextStyle(fontSize: 14, color: contact.online ? c.accent : c.secondaryText)),
            ]),
          ),
          ?trailing,
        ]),
      ),
    );
  }
}

/// Full-width action such as "New Group" above a contact list.
class ActionRow extends StatelessWidget {
  const ActionRow({super.key, required this.icon, required this.title, required this.onTap});
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(children: [
            SizedBox(width: 46, child: Icon(icon, color: context.tg.secondaryText)),
            const SizedBox(width: 14),
            Text(title, style: const TextStyle(fontSize: 16)),
          ]),
        ),
      );
}
