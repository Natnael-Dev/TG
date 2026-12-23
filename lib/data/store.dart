import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show mergeSort;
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

  /// What the other side of a chat appears to be doing. Not persisted.
  final Map<String, ({ActivityKind kind, String? senderId})> activities = {};

  /// Chat ids with an activity showing.
  Set<String> get typing => activities.keys.toSet();

  /// Shows (or, with null, hides) an activity in a chat until it is replaced or
  /// that side sends a message.
  void setActivity(String chatId, ActivityKind? kind, {String? senderId}) {
    if (kind == null) {
      activities.remove(chatId);
    } else {
      activities[chatId] = (kind: kind, senderId: senderId);
    }
    notifyListeners();
  }

  /// Header and chat list text, e.g. "typing" or "Ben is recording audio".
  String? activityLabel(String chatId) {
    final a = activities[chatId];
    if (a == null) return null;
    final group = chat(chatId)?.kind == ChatKind.group;
    final name = group ? contact(a.senderId)?.name.split(' ').first : null;
    return name == null ? '${a.kind.label}…' : '$name is ${a.kind.label}…';
  }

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
      _settleSending();
    } catch (e) {
      // Corrupt or outdated state: start over instead of failing to launch,
      // keeping the text so that the next change does not destroy it.
      debugPrint('Discarding saved state: $e');
      prefs?.setString('$_key.unreadable', raw);
      _seed();
    }
  }

  /// Delivery timers do not survive a restart or a restored backup.
  void _settleSending() {
    for (final m in chats.expand((c) => c.messages)) {
      if (m.status == MessageStatus.sending && !m.manualStatus) {
        m.status = MessageStatus.sent;
      }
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

  /// Adds a message from either side. [senderId] null writes as the local user;
  /// otherwise it arrives from that contact. Without [time] the chat's time
  /// cursor, then the clock, is used.
  Message send(String chatId, String text,
      {MessageType type = MessageType.text,
      String? senderId,
      DateTime? time,
      MessageStatus? status,
      String? replyToId,
      String? forwardedFrom,
      int seed = 0,
      int duration = 0,
      String? media,
      String? fileName,
      int fileSize = 0,
      List<String>? options}) {
    final c = chat(chatId)!;
    final out = senderId == null;
    var at = time;
    if (at == null && c.timeCursor != null) {
      at = c.timeCursor!;
      c.timeCursor = at.add(const Duration(minutes: 1));
    }
    at ??= clock();
    final m = Message(
        id: newId(),
        time: at,
        text: text,
        outgoing: out,
        type: type,
        status: status ?? (out ? MessageStatus.sending : MessageStatus.read),
        senderId: senderId,
        senderName: out ? null : contact(senderId)?.name,
        replyToId: replyToId,
        forwardedFrom: forwardedFrom,
        seed: seed,
        duration: duration,
        media: media,
        fileName: fileName,
        fileSize: fileSize,
        options: options,
        votes: options == null ? null : List.filled(options.length, 0),
        manualStatus: status != null);
    _insert(c, m);
    if (out) {
      c.draft = '';
    } else {
      activities.remove(c.id);
      // A reply implies the earlier messages were seen.
      for (final other in c.messages) {
        if (other.outgoing &&
            !other.time.isAfter(m.time) &&
            other.status != MessageStatus.failed) {
          other.status = MessageStatus.read;
        }
      }
      if (openChatId != c.id) c.unread++;
      _ping(c);
    }
    _changed();
    if (simulate && out && status == null) _deliver(c, m);
    return m;
  }

  /// Keeps history in time order, after messages with the same time.
  void _insert(Chat c, Message m) {
    var i = c.messages.length;
    while (i > 0 && c.messages[i - 1].time.isAfter(m.time)) {
      i--;
    }
    c.messages.insert(i, m);
  }

  void _ping(Chat c) {
    if (!c.muted && toggle('notify.sounds', fallback: false)) {
      SystemSound.play(SystemSoundType.click);
    }
  }

  void _later(int ms, VoidCallback f) =>
      _timers.add(Timer(Duration(milliseconds: ms), f));

  void _deliver(Chat c, Message m) {
    bool gone() => !chats.contains(c) || !c.messages.contains(m);
    void status(MessageStatus s) {
      // A status picked by hand in the meantime wins.
      if (gone() || m.manualStatus || m.status == MessageStatus.read) return;
      m.status = s;
      _changed();
    }

    _later(350, () => status(MessageStatus.sent));
    if (c.kind == ChatKind.saved || c.kind == ChatKind.channel) {
      _later(700, () => status(MessageStatus.read));
      return;
    }
    if (blocked.contains(c.contactId)) return;
    // Read only if someone is there to read it.
    final seen = c.kind == ChatKind.group ? c.onlineCount > 0 : contact(c.contactId)?.online ?? false;
    if (seen || c.autoReply) _later(900, () => status(MessageStatus.read));
    if (c.autoReply) _autoReply(c);
  }

  void _autoReply(Chat c) {
    bool gone() => !chats.contains(c) || blocked.contains(c.contactId);
    final from = c.contactId ?? c.memberIds.firstOrNull;
    if (from == null) return;
    _later(900, () {
      if (!gone()) setActivity(c.id, ActivityKind.typing, senderId: from);
    });
    _later(2400, () {
      if (gone()) return setActivity(c.id, null);
      const replies = ['Got it 👍', 'Sounds good!', 'Let me check and get back to you.', 'Haha, nice', 'Sure, why not?'];
      send(c.id, replies[c.messages.length % replies.length], senderId: from);
    });
  }

  /// Changes anything about an existing message.
  void updateMessage(String chatId, String messageId, void Function(Message m) change) {
    final c = chat(chatId)!;
    final m = c.messages.firstWhere((m) => m.id == messageId);
    final before = m.time;
    final status = m.status;
    change(m);
    if (m.status != status) m.manualStatus = true;
    if (m.senderId != null) {
      m.outgoing = false;
      m.senderName = contact(m.senderId)?.name ?? m.senderName;
    } else if (m.outgoing) {
      m.senderName = null;
    }
    if (m.time != before) {
      c.messages.remove(m);
      _insert(c, m);
    }
    _changed();
  }

  /// Moves every message dated [from] to the date [to], keeping times of day.
  void moveDay(String chatId, DateTime from, DateTime to) {
    final c = chat(chatId)!;
    final days = daysBetween(from, to);
    for (final m in c.messages) {
      if (daysBetween(from, m.time) == 0) m.time = addDays(m.time, days);
    }
    _resort(c);
  }

  /// Moves a whole conversation by a number of calendar days.
  void shiftChat(String chatId, int days) {
    final c = chat(chatId)!;
    for (final m in c.messages) {
      m.time = addDays(m.time, days);
    }
    if (c.timeCursor != null) c.timeCursor = addDays(c.timeCursor!, days);
    _resort(c);
  }

  /// Orders by time; messages with equal times keep their order.
  void _resort(Chat c) {
    mergeSort<Message>(c.messages, compare: (a, b) => a.time.compareTo(b.time));
    _changed();
  }

  /// A reaction added by another participant.
  void reactFromOthers(String chatId, String messageId, String emoji, [int count = 1]) =>
      updateMessage(chatId, messageId, (m) {
        final n = (m.reactions[emoji] ?? 0) + count;
        n <= 0 ? m.reactions.remove(emoji) : m.reactions[emoji] = n;
      });

  /// Marks every message of the local side as read by the other side.
  void markSeenByPeer(String chatId) {
    for (final m in chat(chatId)!.messages) {
      if (m.outgoing && m.status != MessageStatus.failed) m.status = MessageStatus.read;
    }
    _changed();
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

  Chat createGroup(String title,
      {required ChatKind kind,
      int members = 1,
      String description = '',
      List<String> memberIds = const [],
      String? photo}) {
    final c = Chat(
        id: newId(),
        title: title,
        kind: kind,
        memberCount: members,
        isAdmin: true,
        description: description,
        memberIds: [...memberIds],
        photo: photo,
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

  /// Persists edits made directly to a contact and renames wherever they show.
  /// With [previousName], a duplicate chat that was given its own title keeps it.
  void saveContact(Contact person, {String? previousName}) {
    if (!contacts.contains(person) && person.id != me.id) contacts.add(person);
    final only = chats.where((c) => c.contactId == person.id).length == 1;
    for (final c in chats) {
      if (c.contactId == person.id &&
          (only ||
              previousName == null ||
              c.title == previousName ||
              c.title == '$previousName (copy)')) {
        c.title = c.title.endsWith(' (copy)') ? '${person.name} (copy)' : person.name;
      }
      for (final m in c.messages) {
        if (m.senderId == person.id) m.senderName = person.name;
      }
    }
    _changed();
  }

  /// Removes a person, their private chat, calls and group memberships.
  /// Their messages in groups keep their name.
  void deleteContact(String id) {
    contacts.removeWhere((c) => c.id == id);
    chats.removeWhere((c) => c.contactId == id);
    calls.removeWhere((c) => c.contactId == id);
    blocked.remove(id);
    for (final c in chats) {
      if (c.memberIds.remove(id) && c.memberCount > 0) {
        c.memberCount--;
        if (c.onlineCount > c.memberCount) c.onlineCount = c.memberCount;
      }
      if (c.asSenderId == id) c.asSenderId = null;
    }
    _changed();
  }

  /// Persists edits made directly to a chat.
  void saveChat(Chat c) {
    if (c.asSenderId != null && c.kind == ChatKind.group && !c.memberIds.contains(c.asSenderId)) {
      c.asSenderId = null;
    }
    _changed();
  }

  /// A new person with their own private chat.
  Chat createPerson(String name, {String phone = '', String username = '', String? photo}) {
    final person = Contact(
        id: newId(), name: name, phone: phone, username: username, photo: photo, lastSeen: clock());
    contacts.add(person);
    return chatWithContact(person.id);
  }

  Chat duplicateChat(String chatId) {
    final json = chat(chatId)!.toJson()
      ..['id'] = newId()
      ..['title'] = '${chat(chatId)!.title} (copy)'
      ..['pinned'] = false;
    final copy = Chat.fromJson(jsonDecode(jsonEncode(json)));
    chats.add(copy);
    _changed();
    return copy;
  }

  /// Display picture for a contact, chat or the local user ('me').
  String? photoOf(String id) {
    if (id == me.id) return me.photo;
    final c = chat(id);
    if (c != null) return c.photo ?? contact(c.contactId)?.photo;
    return contact(id)?.photo;
  }

  /// Sender options for the composer: the peer, or a group's members.
  List<Contact> othersIn(Chat c) => [
        for (final id in c.kind == ChatKind.group ? c.memberIds : [?c.contactId])
          ?contact(id),
      ];

  void deleteCall(CallRecord r) {
    calls.remove(r);
    _changed();
  }

  /// Persists edits made directly to a call record.
  void saveCall(CallRecord r) {
    if (!calls.contains(r)) calls.add(r);
    calls.sort((a, b) => b.time.compareTo(a.time));
    _changed();
  }

  /// Empties chats, people and calls so the user can start from nothing.
  void removeAllData() {
    contacts.clear();
    calls.clear();
    activities.clear();
    blocked.clear();
    chats = [Chat(id: 'saved', title: 'Saved Messages', kind: ChatKind.saved)];
    _changed();
  }

  /// Conversations and profiles as text. Attached files are not included.
  String exportJson() => jsonEncode({
        'format': 'tg-backup-1',
        'me': me.toJson(),
        'contacts': [for (final c in contacts) c.toJson()],
        'chats': [for (final c in chats) c.toJson()],
        'calls': [for (final c in calls) c.toJson()],
        'blocked': blocked.toList(),
      });

  /// Replaces all data with a backup. Returns false, changing nothing, if the
  /// text is not one.
  bool importJson(String text) {
    try {
      final j = jsonDecode(text) as Map<String, dynamic>;
      if (j['format'] != 'tg-backup-1') return false;
      final newMe = Contact.fromJson(j['me']);
      final people = [for (final c in j['contacts']) Contact.fromJson(c)];
      final rooms = [for (final c in j['chats']) Chat.fromJson(c)];
      final log = [for (final c in j['calls']) CallRecord.fromJson(c)];
      // Backups made before blocks were included keep the current ones.
      final banned = List<String>.from(j['blocked'] ?? blocked.toList())
          .where((id) => people.any((p) => p.id == id))
          .toList();
      me = newMe;
      blocked
        ..clear()
        ..addAll(banned);
      contacts = people;
      chats = rooms;
      calls = log;
      activities.clear();
      _settleSending();
      _changed();
      return true;
    } catch (e) {
      debugPrint('Import failed: $e');
      return false;
    }
  }

  void setBlocked(String contactId, bool value) {
    value ? blocked.add(contactId) : blocked.remove(contactId);
    if (value) activities.removeWhere((id, _) => chat(id)?.contactId == contactId);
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

  void removeToggle(String key) {
    if (toggles.remove(key) != null) _changed();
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
    activities.clear();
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
