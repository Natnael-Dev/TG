import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import 'chat_common.dart';
import 'painters.dart';

/// One message to be sent as the result of the attachment sheet.
typedef Attachment = ({MessageType type, String text, int seed, List<String>? options});

Future<List<Attachment>?> showAttachSheet(BuildContext context) =>
    showModalBottomSheet<List<Attachment>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.tg.surface,
      builder: (_) => const FractionallySizedBox(heightFactor: 0.72, child: EmojiText(child: _AttachSheet())),
    );

Attachment _item(MessageType type, String text, {int seed = 0, List<String>? options}) =>
    (type: type, text: text, seed: seed, options: options);

class _AttachSheet extends StatefulWidget {
  const _AttachSheet();
  @override
  State<_AttachSheet> createState() => _AttachSheetState();
}

class _AttachSheetState extends State<_AttachSheet> {
  int _tab = 0;
  final List<int> _picked = [];
  final List<int> _photos = List.generate(14, (i) => i * 3 + 2);
  final _caption = TextEditingController();

  static const _tabs = <(IconData, String, Color)>[
    (Icons.photo, 'Gallery', Color(0xFF3B9BF0)),
    (Icons.insert_drive_file, 'File', Color(0xFF4FBE68)),
    (Icons.location_on, 'Location', Color(0xFFE45C5C)),
    (Icons.poll, 'Poll', Color(0xFFF0A13A)),
    (Icons.person, 'Contact', Color(0xFFA56BE0)),
  ];

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  void _done(List<Attachment> items) => Navigator.pop(context, items);

  Widget _gallery() => Column(children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text('Generated sample photos (simulation)',
              style: TextStyle(fontSize: 12, color: context.tg.secondaryText)),
        ),
        Expanded(
          child: GridView.count(
            crossAxisCount: 3,
            mainAxisSpacing: 3,
            crossAxisSpacing: 3,
            padding: const EdgeInsets.symmetric(horizontal: 3),
            children: [
              InkWell(
                onTap: () {
                  setState(() {
                    final seed = context.store.clock().millisecond + _photos.length * 7;
                    _photos.insert(0, seed);
                    _picked.add(seed);
                  });
                  toast(context, 'Simulated camera: a generated photo was added');
                },
                child: ColoredBox(
                  color: context.tg.sectionGap,
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.photo_camera, size: 32, color: context.tg.secondaryText),
                    Text('Camera', style: TextStyle(color: context.tg.secondaryText)),
                  ]),
                ),
              ),
              for (final seed in _photos)
                GestureDetector(
                  key: ValueKey('gallery-$seed'),
                  onTap: () => setState(
                      () => _picked.contains(seed) ? _picked.remove(seed) : _picked.add(seed)),
                  child: Stack(fit: StackFit.expand, children: [
                    PhotoArt(seed: seed),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _picked.contains(seed) ? context.tg.accent : Colors.black26,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        child: _picked.contains(seed)
                            ? Text('${_picked.indexOf(seed) + 1}',
                                style: const TextStyle(color: Colors.white, fontSize: 12))
                            : null,
                      ),
                    ),
                  ]),
                ),
            ],
          ),
        ),
        if (_picked.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _caption,
                  decoration: const InputDecoration(hintText: 'Add a caption...', border: InputBorder.none),
                ),
              ),
              Badge(
                label: Text('${_picked.length}'),
                child: IconButton.filled(
                  tooltip: 'Send photos',
                  icon: const Icon(Icons.send),
                  onPressed: () => _done([
                    for (var i = 0; i < _picked.length; i++)
                      _item(MessageType.photo, i == 0 ? _caption.text.trim() : '', seed: _picked[i]),
                  ]),
                ),
              ),
            ]),
          ),
      ]);

  Widget _files() => ListView(children: [
        const SectionHeader('Sample files (simulated storage)'),
        for (final f in const [
          'meeting-notes.txt',
          'trip-budget.xlsx',
          'floor-plan.pdf',
          'demo-recording.mp3',
        ])
          SettingsRow(
              icon: Icons.insert_drive_file_outlined,
              title: f,
              onTap: () => _done([_item(MessageType.file, f)])),
      ]);

  Widget _location() => Column(children: [
        const Expanded(child: MapArt()),
        SettingsRow(
          icon: Icons.my_location,
          title: 'Send my current location',
          subtitle: 'Simulated position; no GPS is used',
          onTap: () => _done([_item(MessageType.location, '')]),
        ),
      ]);

  Widget _contacts() => ListView(children: [
        for (final c in context.store.contacts)
          ListTile(
            leading: Avatar(id: c.id, name: c.name, size: 42),
            title: Text(c.name),
            subtitle: Text(c.phone),
            onTap: () => _done([_item(MessageType.contact, '${c.name}\n${c.phone}')]),
          ),
      ]);

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: Column(children: [
          Expanded(
            child: switch (_tab) {
              0 => _gallery(),
              1 => _files(),
              2 => _location(),
              3 => _PollForm(onCreate: (q, o) => _done([_item(MessageType.poll, q, options: o)])),
              _ => _contacts(),
            },
          ),
          const Divider(height: 1),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(children: [
                for (var i = 0; i < _tabs.length; i++)
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _tab = i),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        CircleAvatar(
                          radius: i == _tab ? 25 : 22,
                          backgroundColor: _tabs[i].$3,
                          child: Icon(_tabs[i].$1, color: Colors.white),
                        ),
                        const SizedBox(height: 4),
                        Text(_tabs[i].$2,
                            style: TextStyle(
                                fontSize: 12, color: i == _tab ? _tabs[i].$3 : context.tg.secondaryText)),
                      ]),
                    ),
                  ),
              ]),
            ),
          ),
        ]),
      );
}

class _PollForm extends StatefulWidget {
  const _PollForm({required this.onCreate});
  final void Function(String question, List<String> options) onCreate;

  @override
  State<_PollForm> createState() => _PollFormState();
}

class _PollFormState extends State<_PollForm> {
  final _question = TextEditingController();
  final _options = [TextEditingController(), TextEditingController()];

  @override
  void dispose() {
    _question.dispose();
    for (final o in _options) {
      o.dispose();
    }
    super.dispose();
  }

  List<String> get _filled =>
      [for (final o in _options) if (o.text.trim().isNotEmpty) o.text.trim()];

  Widget _field(TextEditingController c, String hint, {Widget? suffix}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 21),
        child: TextField(
          controller: c,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(hintText: hint, suffixIcon: suffix),
        ),
      );

  @override
  Widget build(BuildContext context) => ListView(children: [
        const SectionHeader('Question'),
        _field(_question, 'Ask a question'),
        const SectionHeader('Poll options'),
        for (var i = 0; i < _options.length; i++)
          KeyedSubtree(
            key: ObjectKey(_options[i]),
            child: _field(_options[i], 'Option ${i + 1}',
                suffix: _options.length <= 2
                    ? null
                    : IconButton(
                        tooltip: 'Remove option',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          final removed = _options[i];
                          setState(() => _options.removeAt(i));
                          WidgetsBinding.instance.addPostFrameCallback((_) => removed.dispose());
                        },
                      )),
          ),
        if (_options.length < 10)
          SettingsRow(
            icon: Icons.add,
            title: 'Add an option',
            onTap: () => setState(() => _options.add(TextEditingController())),
          ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: _question.text.trim().isEmpty || _filled.length < 2
                ? null
                : () => widget.onCreate(_question.text.trim(), _filled),
            child: const Text('Create poll'),
          ),
        ),
      ]);
}
