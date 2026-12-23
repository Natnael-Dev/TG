import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import '../pickers.dart';
import 'call_screen.dart';

Widget _personRow(BuildContext context, Contact? person, VoidCallback onTap) => SettingsRow(
      title: person?.name ?? 'Choose a person',
      subtitle: 'Person',
      onTap: onTap,
      trailing: person == null
          ? Icon(Icons.chevron_right, color: context.tg.secondaryText)
          : Avatar(id: person.id, name: person.name, size: 36),
    );

/// Adds a call log entry, or edits [record].
class CallEditorScreen extends StatefulWidget {
  const CallEditorScreen({super.key, this.record});
  final CallRecord? record;

  @override
  State<CallEditorScreen> createState() => _CallEditorScreenState();
}

class _CallEditorScreenState extends State<CallEditorScreen> {
  late String? _person = widget.record?.contactId;
  late bool _outgoing = widget.record?.outgoing ?? false;
  late bool _missed = widget.record?.missed ?? false;
  late bool _video = widget.record?.video ?? false;
  DateTime? _time;
  late final _minutes = TextEditingController(text: '${(widget.record?.duration ?? 0) ~/ 60}');
  late final _seconds = TextEditingController(text: '${(widget.record?.duration ?? 0) % 60}');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _time ??= widget.record?.time ?? context.store.clock();
  }

  @override
  void dispose() {
    _minutes.dispose();
    _seconds.dispose();
    super.dispose();
  }

  void _save() {
    final store = context.store;
    if (store.contact(_person) == null) return toast(context, 'Choose a person');
    final record = widget.record ?? CallRecord(contactId: _person!, time: _time!);
    record
      ..contactId = _person!
      ..time = _time!
      ..outgoing = _outgoing
      ..missed = _missed
      ..video = _video
      ..duration = _missed ? 0 : (int.tryParse(_minutes.text) ?? 0) * 60 + (int.tryParse(_seconds.text) ?? 0);
    // Deleted while editing: saving must not bring it back.
    if (widget.record == null || store.calls.contains(record)) store.saveCall(record);
    Navigator.pop(context);
  }

  Widget _number(TextEditingController c, String label, String key) => Expanded(
        child: TextField(
          key: ValueKey(key),
          controller: c,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
          decoration: InputDecoration(labelText: label),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    return Scaffold(
      appBar: AppBar(title: Text(widget.record == null ? 'Add Call' : 'Edit Call'), actions: [
        if (widget.record != null)
          IconButton(
            tooltip: 'Delete call',
            icon: const Icon(Icons.delete_outline),
            onPressed: () {
              store.deleteCall(widget.record!);
              Navigator.pop(context);
            },
          ),
        IconButton(tooltip: 'Save', icon: const Icon(Icons.check), onPressed: _save),
      ]),
      body: ListView(children: [
        _personRow(context, store.contact(_person), () async {
          final p = await pickPerson(context);
          if (p != null && mounted) setState(() => _person = p.id);
        }),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Center(
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: false, label: Text('Incoming')),
                ButtonSegment(value: true, label: Text('Outgoing')),
              ],
              selected: {_outgoing},
              onSelectionChanged: (s) => setState(() => _outgoing = s.first),
            ),
          ),
        ),
        SwitchRow(title: 'Missed', value: _missed, onChanged: (v) => setState(() => _missed = v)),
        SwitchRow(title: 'Video call', value: _video, onChanged: (v) => setState(() => _video = v)),
        SettingsRow(
          title: 'Date and time',
          subtitle: dateTimeLabel(_time!),
          onTap: () async {
            final t = await pickDateTime(context, _time!);
            if (t != null && mounted) setState(() => _time = t);
          },
        ),
        if (!_missed)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21, vertical: 4),
            child: Row(children: [
              _number(_minutes, 'Duration: minutes', 'call-minutes'),
              const SizedBox(width: 16),
              _number(_seconds, 'seconds', 'call-seconds'),
            ]),
          ),
      ]),
    );
  }
}

/// The incoming call waiting to ring, if one was scheduled.
Timer? _pendingCall;

void cancelPendingCall() => _pendingCall?.cancel();

/// Chooses who calls, and when.
class SimulateCallScreen extends StatefulWidget {
  const SimulateCallScreen({super.key});

  static const delays = <String, int>{'Now': 0, '5 s': 5, '15 s': 15, '30 s': 30, '1 min': 60};

  @override
  State<SimulateCallScreen> createState() => _SimulateCallScreenState();
}

class _SimulateCallScreenState extends State<SimulateCallScreen> {
  String? _person;
  bool _video = false;
  int _delay = 0;

  void _start() {
    final store = context.store;
    final id = _person;
    if (store.contact(id) == null) return toast(context, 'Choose a person');
    final video = _video;
    final navigator = Navigator.of(context);
    Route<void> route() => MaterialPageRoute<void>(
        builder: (_) => CallScreen(contactId: id!, video: video, incoming: true));
    cancelPendingCall();
    if (_delay == 0) {
      navigator.pushReplacement(route());
      return;
    }
    _pendingCall = Timer(Duration(seconds: _delay), () {
      // Signed out or the person was deleted in the meantime.
      if (navigator.mounted && store.contact(id) != null) navigator.push(route());
    });
    toast(context, 'Incoming call in $_delay seconds. Keep the app open.');
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    return Scaffold(
      appBar: AppBar(title: const Text('Incoming Call')),
      body: ListView(children: [
        _personRow(context, store.contact(_person), () async {
          final p = await pickPerson(context, title: 'Who is calling?');
          if (p != null && mounted) setState(() => _person = p.id);
        }),
        SwitchRow(title: 'Video call', value: _video, onChanged: (v) => setState(() => _video = v)),
        const SectionHeader('Ring after'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 21),
          child: Wrap(spacing: 8, children: [
            for (final d in SimulateCallScreen.delays.entries)
              ChoiceChip(
                label: Text(d.key),
                selected: _delay == d.value,
                onSelected: (_) => setState(() => _delay = d.value),
              ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(21),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(46), foregroundColor: Colors.white),
            icon: const Icon(Icons.ring_volume),
            label: const Text('Start call'),
            onPressed: _start,
          ),
        ),
      ]),
    );
  }
}
