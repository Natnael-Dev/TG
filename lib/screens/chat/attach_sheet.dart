import 'dart:io';

import 'package:flutter/material.dart';

import '../../data/media.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import 'chat_common.dart';
import 'devices.dart';
import 'painters.dart';
import 'sim.dart' show sideOf;

/// One message to be sent as the result of the attachment sheet.
typedef Attachment = ({
  MessageType type,
  String text,
  int seed,
  int duration,
  List<String>? options,
  String? media,
  String? fileName,
  int fileSize,
});

Future<List<Attachment>?> showAttachSheet(BuildContext context, String chatId) {
  final messenger = ScaffoldMessenger.of(context);
  return showModalBottomSheet<List<Attachment>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.tg.surface,
    builder: (_) => FractionallySizedBox(
        heightFactor: 0.72,
        child: EmojiText(
            child: _AttachSheet(
                chatId: chatId,
                onError: (text) => messenger
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating))))),
  );
}

Attachment _item(MessageType type, String text,
        {int seed = 0,
        int duration = 0,
        List<String>? options,
        String? media,
        String? fileName,
        int fileSize = 0}) =>
    (
      type: type,
      text: text,
      seed: seed,
      duration: duration,
      options: options,
      media: media,
      fileName: fileName,
      fileSize: fileSize,
    );

/// Copies a picked file into the app and describes the message for it.
Future<Attachment> _import(Picked p, MessageType type) async {
  final devices = ChatDevices.instance;
  final media = await Media.import(p.path);
  final file = Media.resolve(media)!;
  var seed = 0, duration = 0;
  if (type == MessageType.photo) {
    seed = ((await devices.imageAspect(file.path) ?? 1) * 1000).round();
  } else if (type == MessageType.video || type == MessageType.audio) {
    final length = await devices.mediaDuration(file.path, video: type == MessageType.video);
    duration = ((length?.inMilliseconds ?? 0) / 1000).round();
    seed = p.name.length;
  }
  return _item(type, type == MessageType.file ? p.name : '',
      seed: seed,
      duration: duration,
      media: media,
      fileName: p.name,
      fileSize: await File(file.path).length());
}

// Android may destroy the app while the camera or gallery is in front. What was
// being picked, and for which chat, is saved so that it still arrives.
const _pendingPick = 'pendingPick:';

/// Sends what the system picker returned to a previous run of the app.
Future<void> recoverLostPicks(AppStore store) async {
  final keys = store.toggles.keys.where((k) => k.startsWith(_pendingPick)).toList();
  if (keys.isEmpty) return;
  final target = keys.last.substring(_pendingPick.length).split('|');
  keys.forEach(store.removeToggle);
  try {
    final type = MessageType.values.byName(target.last);
    for (final picked in await ChatDevices.instance.lostPicks()) {
      final a = await _import(picked, type);
      final chat = store.chat(target.first);
      if (chat == null) return;
      final draft = chat.draft;
      store.send(chat.id, a.text,
          type: a.type,
          seed: a.seed,
          duration: a.duration,
          media: a.media,
          fileName: a.fileName,
          fileSize: a.fileSize,
          senderId: sideOf(store, chat));
      chat.draft = draft;
    }
  } catch (e) {
    debugPrint('Could not recover a picked file: $e');
  }
}

class _AttachSheet extends StatefulWidget {
  const _AttachSheet({required this.chatId, required this.onError});
  final String chatId;
  final ValueChanged<String> onError;

  @override
  State<_AttachSheet> createState() => _AttachSheetState();
}

class _AttachSheetState extends State<_AttachSheet> {
  int _tab = 0;
  final List<int> _picked = [];
  final List<int> _photos = List.generate(14, (i) => i * 3 + 2);
  final _caption = TextEditingController();
  final _place = TextEditingController();
  bool _busy = false;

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
    _place.dispose();
    super.dispose();
  }

  void _done(List<Attachment> items) => _close(items);

  /// Closes this sheet only. A picker hides the app, so by the time it answers
  /// the passcode lock may be on top; a plain pop() would remove that instead.
  void _close([List<Attachment>? items]) {
    final route = ModalRoute.of(context)!;
    final navigator = Navigator.of(context);
    if (route.isCurrent) {
      navigator.pop(items);
    } else if (route.isActive) {
      navigator.removeRoute(route, items);
    }
  }

  /// Runs a picker and sends what was chosen. Cancelling keeps the sheet open.
  Future<void> _pick(MessageType type, Future<List<Picked?>> Function() picker) async {
    if (_busy) return;
    setState(() => _busy = true);
    final store = context.store;
    // Only photos and videos come back after the app was destroyed.
    final pending = type == MessageType.photo || type == MessageType.video
        ? '$_pendingPick${widget.chatId}|${type.name}'
        : null;
    try {
      if (pending != null) store.setToggle(pending, true);
      final List<Picked?> chosen;
      try {
        chosen = await picker();
      } finally {
        if (pending != null) store.removeToggle(pending);
      }
      final items = [for (final p in chosen) if (p != null) await _import(p, type)];
      if (!mounted) return;
      if (items.isEmpty) return setState(() => _busy = false);
      // A caption typed for the samples goes on the first picked photo too.
      final caption = _caption.text.trim();
      if (caption.isNotEmpty && type == MessageType.photo) {
        final f = items.first;
        items[0] = _item(f.type, caption,
            seed: f.seed, media: f.media, fileName: f.fileName, fileSize: f.fileSize);
      }
      _done(items);
    } catch (e) {
      debugPrint('Attaching failed: $e');
      if (!mounted) return;
      widget.onError('Could not attach: check that access is allowed and the file exists');
      _close();
    }
  }

  Widget _tile(IconData icon, String label, VoidCallback onTap) => InkWell(
        onTap: onTap,
        child: ColoredBox(
          color: context.tg.sectionGap,
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 32, color: context.tg.secondaryText),
            Text(label, style: TextStyle(color: context.tg.secondaryText)),
          ]),
        ),
      );

  Widget _gallery() => Column(children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text('From your device, or generated sample photos',
              style: TextStyle(fontSize: 12, color: context.tg.secondaryText)),
        ),
        Expanded(
          child: GridView.count(
            crossAxisCount: 3,
            mainAxisSpacing: 3,
            crossAxisSpacing: 3,
            padding: const EdgeInsets.symmetric(horizontal: 3),
            children: [
              _tile(Icons.photo_camera, 'Camera',
                  () => _pick(MessageType.photo, () async => [await ChatDevices.instance.takePhoto()])),
              _tile(Icons.photo_library_outlined, 'Photos',
                  () => _pick(MessageType.photo, () => ChatDevices.instance.pickImages())),
              _tile(
                  Icons.video_library_outlined,
                  'Videos',
                  () => _pick(MessageType.video,
                      () async => [await ChatDevices.instance.pickVideo(camera: false)])),
              _tile(
                  Icons.videocam_outlined,
                  'Record video',
                  () => _pick(MessageType.video,
                      () async => [await ChatDevices.instance.pickVideo(camera: true)])),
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
        const SectionHeader('From your device'),
        SettingsRow(
            icon: Icons.folder_open,
            title: 'Choose a document',
            onTap: () => _pick(MessageType.file, () => ChatDevices.instance.pickFiles(audio: false))),
        SettingsRow(
            icon: Icons.music_note,
            title: 'Choose music or audio',
            onTap: () => _pick(MessageType.audio, () => ChatDevices.instance.pickFiles(audio: true))),
        const SectionHeader('Sample files (no content)'),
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
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 21),
          child: TextField(
            controller: _place,
            decoration: const InputDecoration(hintText: 'Place name (optional)'),
          ),
        ),
        SettingsRow(
          icon: Icons.my_location,
          title: 'Send this location',
          subtitle: 'Simulated map; no GPS is used',
          onTap: () => _done([_item(MessageType.location, _place.text.trim())]),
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
          if (_busy) const LinearProgressIndicator(),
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
