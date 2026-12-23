import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/format.dart';
import '../contacts/contact_widgets.dart';
import 'call_editor.dart';
import 'call_screen.dart';

/// Local log of simulated calls.
class CallsScreen extends StatefulWidget {
  const CallsScreen({super.key});
  @override
  State<CallsScreen> createState() => _CallsScreenState();
}

class _CallsScreenState extends State<CallsScreen> {
  bool _missedOnly = false;

  void _call(String contactId, bool video) =>
      push(context, CallScreen(contactId: contactId, video: video));

  Future<void> _clear() async {
    final store = context.store;
    final ok = await confirm(context,
        title: 'Clear call history', message: 'Remove all calls from this device?', action: 'Clear');
    if (ok) store.clearCalls();
  }

  void _edit(CallRecord r) => push(context, CallEditorScreen(record: r));

  void _actions(CallRecord r) => showModalBottomSheet<void>(
        context: context,
        builder: (ctx) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SettingsRow(
                icon: Icons.edit_outlined,
                title: 'Edit call',
                onTap: () {
                  Navigator.pop(ctx);
                  _edit(r);
                }),
            SettingsRow(
                icon: Icons.delete_outline,
                color: ctx.tg.destructive,
                title: 'Delete call',
                onTap: () {
                  Navigator.pop(ctx);
                  context.store.deleteCall(r);
                }),
          ]),
        ),
      );

  Widget _row(CallRecord r) {
    final store = context.store;
    final contact = store.contact(r.contactId);
    final name = contact?.name ?? 'Unknown';
    final direction = r.missed ? 'Missed' : (r.outgoing ? 'Outgoing' : 'Incoming');
    final now = store.clock();
    final time = listTime(r.time, now);
    final sameDay = time == clockTime(r.time);
    return InkWell(
      onTap: () => _call(r.contactId, r.video),
      onLongPress: () => _actions(r),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
        child: Row(children: [
          Avatar(id: r.contactId, name: name, size: 46),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: r.missed ? context.tg.destructive : context.tg.text)),
              const SizedBox(height: 2),
              Row(children: [
                Icon(r.outgoing ? Icons.call_made : Icons.call_received,
                    size: 15, color: r.missed ? context.tg.destructive : context.tg.check),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                      '${sameDay ? '$direction, $time' : '$direction, $time at ${clockTime(r.time)}'}'
                      '${r.duration > 0 ? ' (${durationLabel(r.duration)})' : ''}',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, color: context.tg.secondaryText)),
                ),
              ]),
            ]),
          ),
          IconButton(
            tooltip: r.video ? 'Video call $name' : 'Call $name',
            icon: Icon(r.video ? Icons.videocam_outlined : Icons.call_outlined, color: context.tg.accent),
            onPressed: () => _call(r.contactId, r.video),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final calls = context.store.calls.where((c) => !_missedOnly || c.missed).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Calls'), actions: [
        if (context.store.calls.isNotEmpty)
          IconButton(tooltip: 'Clear call history', icon: const Icon(Icons.delete_sweep_outlined), onPressed: _clear),
        PopupMenuButton<Widget>(
          tooltip: 'Call simulator',
          onSelected: (page) => push(context, page),
          itemBuilder: (_) => const [
            PopupMenuItem(value: CallEditorScreen(), child: Text('Add call record')),
            PopupMenuItem(value: SimulateCallScreen(), child: Text('Simulate incoming call')),
          ],
        ),
      ]),
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        tooltip: 'New call',
        shape: const CircleBorder(),
        backgroundColor: context.tg.accent,
        foregroundColor: Colors.white,
        onPressed: () => push(context, const _NewCallScreen()),
        child: const Icon(Icons.add_call),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: false, label: Text('All')),
              ButtonSegment(value: true, label: Text('Missed')),
            ],
            selected: {_missedOnly},
            onSelectionChanged: (s) => setState(() => _missedOnly = s.first),
          ),
        ),
        Expanded(
          child: calls.isEmpty
              ? EmptyState(
                  icon: Icons.call_outlined,
                  title: _missedOnly ? 'No missed calls' : 'No calls yet',
                  message: 'Calls here are simulated and stay on this device.')
              : ListView(children: [for (final r in calls) _row(r)]),
        ),
      ]),
    );
  }
}

class _NewCallScreen extends StatelessWidget {
  const _NewCallScreen();

  @override
  Widget build(BuildContext context) {
    final contacts = sortedContacts(context.store.contacts, byName: true);
    Widget button(String contactId, bool video, String name) => IconButton(
          tooltip: video ? 'Video call $name' : 'Call $name',
          icon: Icon(video ? Icons.videocam_outlined : Icons.call_outlined, color: context.tg.accent),
          onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
              builder: (_) => CallScreen(contactId: contactId, video: video))),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('New Call')),
      body: contacts.isEmpty
          ? const EmptyState(icon: Icons.people_outline, title: 'No contacts yet')
          : ListView(children: [
              for (final c in contacts)
                ContactRow(c,
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      button(c.id, false, c.name),
                      button(c.id, true, c.name),
                    ])),
            ]),
    );
  }
}
