import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/media.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../theme/tg_theme.dart';
import '../widgets/common.dart';
import '../widgets/format.dart';

/// Returns the path of an image chosen on the device, or null. Tests replace it.
Future<String?> Function() pickImagePath = _fromGallery;

Future<String?> _fromGallery() async =>
    (await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 90))?.path;

/// Picks an image and copies it into app storage. Returns its [Media]
/// reference, or null when nothing was chosen or it could not be read.
Future<String?> pickImage(BuildContext context) async {
  try {
    final path = await pickImagePath();
    return path == null ? null : await Media.import(path);
  } catch (e) {
    debugPrint('Could not add image: $e');
    if (context.mounted) toast(context, 'Could not add that image');
    return null;
  }
}

/// Round picture with a camera badge; tapping chooses or removes the photo.
/// [photo] is shown rather than the stored one, so unsaved choices preview.
class PhotoField extends StatelessWidget {
  const PhotoField({super.key, required this.photo, required this.name, required this.onChanged, this.id = ''});
  final String id, name;
  final String? photo;
  final ValueChanged<String?> onChanged;

  Future<void> _tap(BuildContext context) async {
    var remove = false;
    if (photo != null) {
      final choice = await showModalBottomSheet<bool>(
        context: context,
        builder: (ctx) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SettingsRow(
                icon: Icons.photo_library_outlined,
                title: 'Choose photo',
                onTap: () => Navigator.pop(ctx, false)),
            SettingsRow(
                icon: Icons.delete_outline,
                color: ctx.tg.destructive,
                title: 'Remove photo',
                onTap: () => Navigator.pop(ctx, true)),
          ]),
        ),
      );
      if (choice == null || !context.mounted) return;
      remove = choice;
    }
    if (remove) return onChanged(null);
    final picked = await pickImage(context);
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final file = Media.resolve(photo);
    final placeholder = Container(
      width: 90,
      height: 90,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
            colors: avatarColors(id), begin: Alignment.topCenter, end: Alignment.bottomCenter),
      ),
      child: name.trim().isEmpty
          ? const Icon(Icons.person, color: Colors.white, size: 46)
          : Text(initials(name),
              textScaler: TextScaler.noScaling,
              style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w700)),
    );
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Semantics(
          button: true,
          label: 'Set photo',
          child: InkWell(
            key: const ValueKey('photo-field'),
            customBorder: const CircleBorder(),
            onTap: () => _tap(context),
            child: Stack(children: [
              file == null
                  ? placeholder
                  : ClipOval(
                      child: Image.file(file,
                          width: 90,
                          height: 90,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => placeholder)),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                      color: context.tg.accent,
                      shape: BoxShape.circle,
                      border: Border.all(color: context.tg.background, width: 2)),
                  child: const Icon(Icons.photo_camera, size: 16, color: Colors.white),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Lets the user choose one contact. With [me], the local user is offered too.
Future<Contact?> pickPerson(BuildContext context, {bool me = false, String title = 'Choose a person'}) {
  final store = context.store;
  final people = [
    if (me) store.me,
    ...[...store.contacts]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())),
  ];
  return showDialog<Contact>(
    context: context,
    builder: (ctx) => SimpleDialog(title: Text(title), children: [
      for (final p in people)
        ListTile(
          leading: Avatar(id: p.id, name: p.name, size: 40),
          title: Text(p.id == store.me.id ? '${p.name} (you)' : p.name),
          onTap: () => Navigator.pop(ctx, p),
        ),
      if (people.isEmpty)
        const Padding(padding: EdgeInsets.all(24), child: Text('No contacts yet. Add one first.')),
    ]),
  );
}

/// Date then time picker; null if either is dismissed.
Future<DateTime?> pickDateTime(BuildContext context, DateTime initial) async {
  final date = await showDatePicker(
      context: context, initialDate: initial, firstDate: DateTime(2000), lastDate: DateTime(2100));
  if (date == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(initial),
    builder: (ctx, child) =>
        MediaQuery(data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true), child: child!),
  );
  if (time == null) return null;
  return DateTime(date.year, date.month, date.day, time.hour, time.minute);
}

/// "Jun 15, 2026 at 14:30"
String dateTimeLabel(DateTime t) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${months[t.month - 1]} ${t.day}, ${t.year} at ${clockTime(t)}';
}

/// Asks for one line of text; null when cancelled.
Future<String?> askText(BuildContext context,
    {required String title, String initial = '', String label = '', TextInputType? keyboard, int? maxLength, String action = 'OK'}) {
  var value = initial;
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextFormField(
        key: const ValueKey('ask-text'),
        initialValue: initial,
        autofocus: true,
        keyboardType: keyboard,
        maxLength: maxLength,
        decoration: InputDecoration(labelText: label),
        onChanged: (v) => value = v,
        onFieldSubmitted: (v) => Navigator.pop(ctx, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(ctx, value), child: Text(action)),
      ],
    ),
  );
}
