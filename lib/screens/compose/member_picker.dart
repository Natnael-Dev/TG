import 'package:flutter/material.dart';

import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import '../contacts/contact_widgets.dart';

/// Multi-select contact list with removable chips and search.
class MemberPicker extends StatefulWidget {
  const MemberPicker({super.key, required this.selected, required this.onChanged});
  final Set<String> selected;
  final VoidCallback onChanged;

  @override
  State<MemberPicker> createState() => _MemberPickerState();
}

class _MemberPickerState extends State<MemberPicker> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _toggle(String id) {
    setState(() => widget.selected.remove(id) || widget.selected.add(id));
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final q = _query.text.trim().toLowerCase();
    final list = sortedContacts(store.contacts, byName: true)
        .where((c) => c.name.toLowerCase().contains(q))
        .toList();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
        child: Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
          for (final id in widget.selected)
            InputChip(
              avatar: Avatar(id: id, name: store.contact(id)?.name ?? '', size: 24),
              label: Text(store.contact(id)?.name.split(' ').first ?? ''),
              onDeleted: () => _toggle(id),
              onPressed: () => _toggle(id),
            ),
          TextField(
            key: const ValueKey('member-search'),
            controller: _query,
            decoration: const InputDecoration(hintText: 'Who would you like to add?', border: InputBorder.none),
            onChanged: (_) => setState(() {}),
          ),
        ]),
      ),
      Divider(height: 1, color: context.tg.divider),
      Expanded(
        child: list.isEmpty
            ? const EmptyState(icon: Icons.search_off, title: 'No results')
            : ListView(children: [
                for (final c in list)
                  ContactRow(c, selected: widget.selected.contains(c.id), onTap: () => _toggle(c.id)),
              ]),
      ),
    ]);
  }
}
