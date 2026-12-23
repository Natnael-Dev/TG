import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'seed.dart';

/// Single source of truth. Everything is a local simulation: no network.
class AppStore extends ChangeNotifier {
  AppStore({this.prefs, DateTime Function()? clock, this.simulate = true})
      : clock = clock ?? DateTime.now {
    _load();
  }

  static const _key = 'tg.state.v1';

  final SharedPreferences? prefs;
  final DateTime Function() clock;

  /// Whether outgoing messages are delivered and answered on timers.
  final bool simulate;

  late List<Contact> contacts;
  late List<Chat> chats;
  late List<CallRecord> calls;
  Contact me = Contact(id: 'me', name: 'You', phone: '+1 555 0100', username: 'demo_user');
  ThemeMode themeMode = ThemeMode.system;
  bool signedIn = false;
  double textSize = 16;

  /// Chat background colour (ARGB); null follows the theme.
  int? wallpaper;
  final Set<String> seenStories = {};
  final Set<String> blocked = {};
  final Map<String, bool> toggles = {};

  /// Chat ids whose peer is currently "typing".
  final Set<String> typing = {};

  /// The chat on screen, so replies to it don't count as unread.
  String? openChatId;

  final List<Timer> _timers = [];
  int _seq = 0;

  String newId() => '${clock().microsecondsSinceEpoch}-${_seq++}';

  void _seed() {
    final s = seedData(clock());
    contacts = s.contacts;
    chats = s.chats;
    calls = s.calls;
  }

  void _load() {
    final raw = prefs?.getString(_key);
    if (raw == null) return _seed();
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      contacts = [for (final c in j['contacts']) Contact.fromJson(c)];
      chats = [for (final c in j['chats']) Chat.fromJson(c)];
      calls = [for (final c in j['calls']) CallRecord.fromJson(c)];
      me = Contact.fromJson(j['me']);
      themeMode = ThemeMode.values.byName(j['themeMode']);
      signedIn = j['signedIn'];
      textSize = (j['textSize'] as num).toDouble();
      blocked.addAll(List<String>.from(j['blocked']));
      wallpaper = j['wallpaper'];
      seenStories.addAll(List<String>.from(j['seenStories'] ?? const []));
      toggles.addAll(Map<String, bool>.from(j['toggles']));
      // Delivery timers do not survive a restart.
      for (final m in chats.expand((c) => c.messages)) {
        if (m.status == MessageStatus.sending) m.status = MessageStatus.sent;
      }
    } catch (e) {
      // Corrupt or outdated state: start over instead of failing to launch.
      debugPrint('Discarding saved state: $e');
      _seed();
    }
  }

  void _changed() {
    notifyListeners();
    prefs?.setString(
        _key,
        jsonEncode({
          'contacts': [for (final c in contacts) c.toJson()],
          'chats': [for (final c in chats) c.toJson()],
          'calls': [for (final c in calls) c.toJson()],
          'me': me.toJson(),
          'themeMode': themeMode.name,
          'signedIn': signedIn,
          'textSize': textSize,
          'blocked': blocked.toList(),
          'wallpaper': wallpaper,
          'seenStories': seenStories.toList(),
          'toggles': toggles,
        }));
  }

  // Queries

  Chat? chat(String id) => chats.where((c) => c.id == id).firstOrNull;
  Contact? contact(String? id) => contacts.where((c) => c.id == id).firstOrNull;

  /// Chats for the main list (or the archive): pinned first, then newest.
  List<Chat> visibleChats({bool archived = false}) {
    final list = chats.where((c) => c.archived == archived).toList();
    list.sort((a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      final at = a.last?.time, bt = b.last?.time;
      if (at == null || bt == null) return at == null ? (bt == null ? 0 : -1) : 1;
      return bt.compareTo(at);
    });
    return list;
  }

  // Messages

  Message send(String chatId, String text,
      {MessageType type = MessageType.text,
      String? replyToId,
      String? forwardedFrom,
      int seed = 0,
      int duration = 0,
      List<String>? options}) {
    final c = chat(chatId)!;
    final m = Message(
        id: newId(),
        time: clock(),
        text: text,
        outgoing: true,
        type: type,
        status: MessageStatus.sending,
        replyToId: replyToId,
        forwardedFrom: forwardedFrom,
        seed: seed,
        duration: duration,
        options: options,
        votes: options == null ? null : List.filled(options.length, 0));
    c.messages.add(m);
    c.draft = '';
    _changed();
    if (simulate) _deliver(c, m);
    return m;
  }

  void _later(int ms, VoidCallback f) =>
      _timers.add(Timer(Duration(milliseconds: ms), f));

  void _deliver(Chat c, Message m) {
    void status(MessageStatus s) {
      m.status = s;
      _changed();
    }

    _later(350, () => status(MessageStatus.sent));
    if (c.kind == ChatKind.saved || c.kind == ChatKind.channel) {
      _later(700, () => status(MessageStatus.read));
      return;
    }
    if (blocked.contains(c.contactId)) return;
    // The chat may be deleted, or the peer blocked, while a timer is pending.
    bool gone() => !chats.contains(c) || blocked.contains(c.contactId);
    _later(900, () {
      if (gone()) return;
      status(MessageStatus.read);
      typing.add(c.id);
      notifyListeners();
    });
    _later(2400, () {
      typing.remove(c.id);
      if (gone()) return notifyListeners();
      const replies = ['Got it 👍', 'Sounds good!', 'Let me check and get back to you.', 'Haha, nice', 'Sure, why not?'];
      c.messages.add(Message(
          id: newId(),
          time: clock(),
          text: replies[c.messages.length % replies.length],
          senderName: c.kind == ChatKind.group ? 'Ben Carter' : null));
      if (openChatId != c.id) c.unread++;
      if (!c.muted && toggle('notify.sounds', fallback: false)) {
        SystemSound.play(SystemSoundType.click);
      }
      _changed();
    });
  }

  void editMessage(String chatId, String messageId, String text) {
    final m = chat(chatId)!.messages.firstWhere((m) => m.id == messageId);
    m.text = text;
    m.edited = true;
    _changed();
  }

  void deleteMessages(String chatId, Set<String> ids) {
    chat(chatId)!.messages.removeWhere((m) => ids.contains(m.id));
    _changed();
  }

  void togglePinMessage(String chatId, String messageId) {
    final m = chat(chatId)!.messages.firstWhere((m) => m.id == messageId);
    m.pinned = !m.pinned;
    _changed();
  }

  void react(String chatId, String messageId, String emoji) {
    final m = chat(chatId)!.messages.firstWhere((m) => m.id == messageId);
    final old = m.myReaction;
    if (old != null) {
      final count = (m.reactions[old] ?? 1) - 1;
      count <= 0 ? m.reactions.remove(old) : m.reactions[old] = count;
    }
    if (old == emoji) {
      m.myReaction = null;
    } else {
      m.myReaction = emoji;
      m.reactions[emoji] = (m.reactions[emoji] ?? 0) + 1;
    }
    _changed();
  }

  void vote(String chatId, String messageId, int option) {
    final m = chat(chatId)!.messages.firstWhere((m) => m.id == messageId);
    if (m.myVote != null) return;
    m.myVote = option;
    m.votes[option]++;
    _changed();
  }

  // Chats

  void markRead(String chatId) {
    final c = chat(chatId);
    if (c == null || c.unread == 0) return;
    c.unread = 0;
    _changed();
  }

  void setDraft(String chatId, String draft) {
    final c = chat(chatId);
    if (c == null || c.draft == draft) return;
    c.draft = draft;
    _changed();
  }

  void updateChat(String chatId, {bool? pinned, bool? muted, bool? archived, int? unread}) {
    final c = chat(chatId)!;
    c.pinned = pinned ?? c.pinned;
    c.muted = muted ?? c.muted;
    c.archived = archived ?? c.archived;
    c.unread = unread ?? c.unread;
    _changed();
  }

  void deleteChat(String chatId) {
    chats.removeWhere((c) => c.id == chatId);
    _changed();
  }

  void clearHistory(String chatId) {
    chat(chatId)!.messages.clear();
    _changed();
  }

  /// Returns the existing private chat with a contact, creating it if needed.
  Chat chatWithContact(String contactId) {
    final existing = chats.where((c) => c.contactId == contactId).firstOrNull;
    if (existing != null) return existing;
    final c = Chat(id: newId(), title: contact(contactId)!.name, contactId: contactId);
    chats.add(c);
    _changed();
    return c;
  }

  Chat createGroup(String title, {required ChatKind kind, int members = 1, String description = ''}) {
    final c = Chat(
        id: newId(),
        title: title,
        kind: kind,
        memberCount: members,
        isAdmin: true,
        description: description,
        messages: [
          Message(
              id: newId(),
              time: clock(),
              type: MessageType.service,
              text: kind == ChatKind.channel ? 'Channel created' : 'You created the group'),
        ]);
    chats.add(c);
    _changed();
    return c;
  }

  // Contacts, calls, account

  Contact addContact(String name, String phone) {
    final c = Contact(id: newId(), name: name, phone: phone, lastSeen: clock());
    contacts.add(c);
    _changed();
    return c;
  }

  void setBlocked(String contactId, bool value) {
    value ? blocked.add(contactId) : blocked.remove(contactId);
    if (value) typing.removeWhere((id) => chat(id)?.contactId == contactId);
    _changed();
  }

  void addCall(CallRecord r) {
    calls.insert(0, r);
    _changed();
  }

  void clearCalls() {
    calls.clear();
    _changed();
  }

  bool toggle(String key, {bool fallback = true}) => toggles[key] ?? fallback;

  void setToggle(String key, bool value) {
    toggles[key] = value;
    _changed();
  }

  void setThemeMode(ThemeMode mode) {
    themeMode = mode;
    _changed();
  }

  void setTextSize(double size) {
    textSize = size;
    _changed();
  }

  void setWallpaper(int? argb) {
    wallpaper = argb;
    _changed();
  }

  void markStorySeen(String contactId) {
    if (seenStories.add(contactId)) _changed();
  }

  void clearAllHistory() {
    for (final c in chats) {
      c.messages.clear();
      c.unread = 0;
    }
    _changed();
  }

  void updateProfile({String? name, String? username, String? bio}) {
    me.name = name ?? me.name;
    me.username = username ?? me.username;
    me.bio = bio ?? me.bio;
    _changed();
  }

  void signIn(String phone) {
    signedIn = true;
    me.phone = phone;
    _changed();
  }

  void signOut() {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
    typing.clear();
    signedIn = false;
    blocked.clear();
    toggles.clear();
    seenStories.clear();
    wallpaper = null;
    me = Contact(id: 'me', name: 'You', phone: '+1 555 0100', username: 'demo_user');
    _seed();
    _changed();
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }
}

/// Rebuilds dependants whenever the store changes.
class StoreScope extends InheritedNotifier<AppStore> {
  const StoreScope({super.key, required AppStore store, required super.child})
      : super(notifier: store);
}

extension StoreContext on BuildContext {
  AppStore get store =>
      dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}
