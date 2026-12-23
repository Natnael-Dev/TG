import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import 'settings_common.dart';

Widget _toggle(BuildContext context, String key, String title, {String? subtitle, bool fallback = true}) {
  final store = context.store;
  return SwitchRow(
    title: title,
    subtitle: subtitle,
    value: store.toggle(key, fallback: fallback),
    onChanged: (v) => store.setToggle(key, v),
  );
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final muted = store.chats.where((c) => c.muted).toList();
    return SettingsPage(title: 'Notifications and Sounds', children: [
      const SectionGap(note: 'This demo never posts system notifications. These preferences are saved on this device.'),
      const SectionHeader('Message notifications'),
      _toggle(context, 'notify.private', 'Private Chats'),
      _toggle(context, 'notify.groups', 'Groups'),
      _toggle(context, 'notify.channels', 'Channels'),
      _toggle(context, 'notify.preview', 'Message preview', subtitle: 'Show text in notifications'),
      const SectionGap(),
      const SectionHeader('In-app notifications'),
      SwitchRow(
        title: 'Sounds',
        subtitle: 'Turning this on plays a system click',
        value: store.toggle('notify.sounds', fallback: false),
        onChanged: (v) {
          store.setToggle('notify.sounds', v);
          if (v) SystemSound.play(SystemSoundType.click);
        },
      ),
      _toggle(context, 'notify.inAppVibrate', 'In-App Vibrate'),
      _toggle(context, 'notify.badge', 'Badge Counter'),
      const SectionGap(),
      const SectionHeader('Muted chats'),
      if (muted.isEmpty) const SettingsRow(title: 'No muted chats'),
      for (final c in muted)
        SettingsRow(
          title: c.title,
          trailing: TextButton(onPressed: () => store.updateChat(c.id, muted: false), child: const Text('Unmute')),
        ),
      const SectionGap(),
      SettingsRow(
        title: 'Reset All Notifications',
        color: context.tg.destructive,
        onTap: () async {
          if (await confirm(context, title: 'Reset notifications', message: 'Restore default notification settings and unmute all chats?', action: 'Reset')) {
            store.toggles.removeWhere((k, _) => k.startsWith('notify.'));
            for (final c in store.chats) {
              c.muted = false;
            }
            store.setToggle('notify.private', true); // persist and notify
          }
        },
      ),
    ]);
  }
}

class DataStorageScreen extends StatelessWidget {
  const DataStorageScreen({super.key});

  static String sizeLabel(int bytes) =>
      bytes < 1024 ? '$bytes B' : '${(bytes / 1024).toStringAsFixed(1)} KB';

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final messages = [for (final c in store.chats) ...c.messages];
    final bytes = utf8.encode(jsonEncode([for (final c in store.chats) c.toJson()])).length;
    int count(MessageType t) => messages.where((m) => m.type == t).length;
    return SettingsPage(title: 'Data and Storage', children: [
      const SectionHeader('Storage usage'),
      SettingsRow(icon: Icons.storage, title: 'Local chat data', value: sizeLabel(bytes)),
      SettingsRow(icon: Icons.chat_outlined, title: 'Messages', value: '${messages.length}'),
      SettingsRow(icon: Icons.photo_outlined, title: 'Photos', value: '${count(MessageType.photo)}'),
      SettingsRow(icon: Icons.insert_drive_file_outlined, title: 'Files', value: '${count(MessageType.file)}'),
      SettingsRow(
        icon: Icons.delete_sweep_outlined,
        color: context.tg.destructive,
        title: 'Clear All Chats',
        subtitle: 'Remove every message on this device',
        onTap: () async {
          if (await confirm(context,
              title: 'Clear all chats',
              message: 'Delete the messages in every chat, including Saved Messages? This cannot be undone.',
              action: 'Clear All')) {
            store.clearAllHistory();
          }
        },
      ),
      const SectionGap(note: 'Media in this demo is drawn on the device, so there is no cache to clear.'),
      const SectionHeader('Automatic media download'),
      _toggle(context, 'data.autoMobile', 'When using mobile data'),
      _toggle(context, 'data.autoWifi', 'When connected on Wi-Fi'),
      _toggle(context, 'data.autoRoaming', 'When roaming', fallback: false),
      const SectionGap(),
      const SectionHeader('Other'),
      _toggle(context, 'data.saveToGallery', 'Save to Gallery', fallback: false),
      _toggle(context, 'data.streaming', 'Streaming'),
      const SectionGap(note: 'Download preferences are saved but have no effect: this demo never uses the network.'),
    ]);
  }
}

class PowerSavingScreen extends StatelessWidget {
  const PowerSavingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final on = store.toggle('power.saving', fallback: false);
    const effects = {
      'power.stickers': 'Animated stickers',
      'power.emoji': 'Animated emoji',
      'power.effects': 'Chat effects',
      'power.autoplay': 'Autoplay video and GIFs',
      'power.transitions': 'Screen transitions',
    };
    return SettingsPage(title: 'Power Saving', children: [
      _toggle(context, 'power.saving', 'Power saving mode', fallback: false),
      const SectionGap(note: 'Turns all the effects below off.'),
      const SectionHeader('Effects'),
      for (final e in effects.entries)
        SwitchRow(
          title: e.value,
          value: !on && store.toggle(e.key),
          onChanged: (v) {
            if (on) {
              toast(context, 'Turn off power saving mode first');
              return;
            }
            store.setToggle(e.key, v);
          },
        ),
      const SectionGap(note: 'Saved on this device. The demo does not yet change its animations based on these.'),
    ]);
  }
}

class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context) => SettingsPage(title: 'Language', children: [
        SettingsRow(
          title: 'English',
          subtitle: 'English',
          trailing: Icon(Icons.check, color: context.tg.accent),
        ),
        const SectionGap(note: 'English is the only language included in this demo.'),
      ]);
}

class DevicesScreen extends StatelessWidget {
  const DevicesScreen({super.key});

  static const sessions = [
    (id: 'desktop', name: 'Sample Desktop', detail: 'Desktop app · example session', icon: Icons.computer),
    (id: 'tablet', name: 'Sample Tablet', detail: 'Tablet app · example session', icon: Icons.tablet_mac),
  ];

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final others = [for (final s in sessions) if (!store.toggle('session.ended.${s.id}', fallback: false)) s];
    Future<void> end(List<String> ids, String message) async {
      if (!await confirm(context, title: 'Terminate', message: message, action: 'Terminate')) return;
      for (final id in ids) {
        store.setToggle('session.ended.$id', true);
      }
    }

    return SettingsPage(title: 'Devices', children: [
      SettingsRow(
        icon: Icons.qr_code_scanner,
        color: context.tg.accent,
        title: 'Link Desktop Device',
        onTap: () => explain(context, 'Link a device', 'Linking by QR code needs a real account server and camera access, so it is not available in this demo.'),
      ),
      const SectionGap(),
      const SectionHeader('This device'),
      const SettingsRow(icon: Icons.smartphone, title: 'This phone', subtitle: 'TG 1.0.0 · online'),
      if (others.isNotEmpty)
        SettingsRow(
          icon: Icons.back_hand_outlined,
          color: context.tg.destructive,
          title: 'Terminate All Other Sessions',
          onTap: () => end([for (final s in others) s.id], 'Terminate all other sample sessions?'),
        ),
      const SectionGap(),
      const SectionHeader('Other sessions (simulated)'),
      for (final s in others)
        SettingsRow(
          icon: s.icon,
          title: s.name,
          subtitle: s.detail,
          onTap: () => end([s.id], 'Terminate ${s.name}?'),
        ),
      if (others.isEmpty) const SettingsRow(title: 'No other sessions'),
      const SectionGap(note: 'These are examples; no other device is signed in.'),
    ]);
  }
}

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) => SettingsPage(title: 'Help', children: [
        SettingsRow(
          icon: Icons.chat_outlined,
          title: 'Ask a Question',
          onTap: () => explain(context, 'Ask a Question', 'There is no support team behind this demo, so questions cannot be sent.'),
        ),
        SettingsRow(icon: Icons.help_outline, title: 'FAQ', onTap: () => push(context, const _FaqScreen())),
        SettingsRow(
          icon: Icons.privacy_tip_outlined,
          title: 'Privacy Policy',
          onTap: () => explain(context, 'Privacy', 'Everything you type stays in local storage on this device. Nothing is sent anywhere. Logging out erases it.'),
        ),
        SettingsRow(
          icon: Icons.info_outline,
          title: 'About',
          onTap: () => explain(context, 'TG 1.0.0', 'A private learning project that imitates a messenger interface. It is not affiliated with Telegram and everything in it is simulated.'),
        ),
      ]);
}

class _FaqScreen extends StatelessWidget {
  const _FaqScreen();

  @override
  Widget build(BuildContext context) {
    const faq = {
      'Are my messages sent to anyone?': 'No. Messages, replies and calls are simulated on this device.',
      'Why did someone reply to me?': 'That chat has Auto-reply on. Turn it off under Edit chat.',
      'How do I start over?': 'Log out from Settings. This resets all local data.',
    };
    return SettingsPage(title: 'FAQ', children: [
      for (final e in faq.entries)
        ExpansionTile(
          title: Text(e.key),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedAlignment: Alignment.centerLeft,
          children: [Text(e.value)],
        ),
    ]);
  }
}
