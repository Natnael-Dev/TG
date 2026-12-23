enum ChatKind { private, group, channel, bot, saved }

enum MessageStatus { sending, sent, read }

enum MessageType { text, photo, file, voice, location, contact, poll, service }

class Contact {
  Contact({
    required this.id,
    required this.name,
    this.phone = '',
    this.username = '',
    this.bio = '',
    this.online = false,
    this.lastSeen,
  });
  final String id;
  String name, phone, username, bio;
  bool online;
  DateTime? lastSeen;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'username': username,
        'bio': bio,
        'online': online,
        'lastSeen': lastSeen?.toIso8601String(),
      };

  factory Contact.fromJson(Map<String, dynamic> j) => Contact(
        id: j['id'],
        name: j['name'],
        phone: j['phone'] ?? '',
        username: j['username'] ?? '',
        bio: j['bio'] ?? '',
        online: j['online'] ?? false,
        lastSeen: DateTime.tryParse(j['lastSeen'] ?? ''),
      );
}

class Message {
  Message({
    required this.id,
    required this.time,
    this.text = '',
    this.outgoing = false,
    this.type = MessageType.text,
    this.status = MessageStatus.read,
    this.senderName,
    this.replyToId,
    this.forwardedFrom,
    this.edited = false,
    this.pinned = false,
    this.seed = 0,
    this.duration = 0,
    this.views = 0,
    List<String>? options,
    List<int>? votes,
    this.myVote,
    Map<String, int>? reactions,
    this.myReaction,
  })  : options = options ?? [],
        votes = votes ?? [],
        reactions = reactions ?? {};

  final String id;
  final DateTime time;

  /// Body text; caption for photos, file name for files, question for polls.
  String text;
  final bool outgoing;
  final MessageType type;
  MessageStatus status;
  final String? senderName;
  final String? replyToId;
  final String? forwardedFrom;
  bool edited, pinned;

  /// Seed for locally generated artwork and waveforms.
  final int seed;

  /// Voice length in seconds.
  final int duration;

  /// Channel post view count.
  final int views;
  final List<String> options;
  final List<int> votes;
  int? myVote;
  final Map<String, int> reactions;
  String? myReaction;

  String get preview => switch (type) {
        MessageType.photo => text.isEmpty ? 'Photo' : '🖼 $text',
        MessageType.file => '📎 $text',
        MessageType.voice => 'Voice message',
        MessageType.location => 'Location',
        MessageType.contact => 'Contact',
        MessageType.poll => '📊 $text',
        _ => text,
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'time': time.toIso8601String(),
        'text': text,
        'outgoing': outgoing,
        'type': type.name,
        'status': status.name,
        'senderName': senderName,
        'replyToId': replyToId,
        'forwardedFrom': forwardedFrom,
        'edited': edited,
        'pinned': pinned,
        'seed': seed,
        'duration': duration,
        'views': views,
        'options': options,
        'votes': votes,
        'myVote': myVote,
        'reactions': reactions,
        'myReaction': myReaction,
      };

  factory Message.fromJson(Map<String, dynamic> j) => Message(
        id: j['id'],
        time: DateTime.parse(j['time']),
        text: j['text'] ?? '',
        outgoing: j['outgoing'] ?? false,
        type: MessageType.values.byName(j['type']),
        status: MessageStatus.values.byName(j['status']),
        senderName: j['senderName'],
        replyToId: j['replyToId'],
        forwardedFrom: j['forwardedFrom'],
        edited: j['edited'] ?? false,
        pinned: j['pinned'] ?? false,
        seed: j['seed'] ?? 0,
        duration: j['duration'] ?? 0,
        views: j['views'] ?? 0,
        options: List<String>.from(j['options'] ?? const []),
        votes: List<int>.from(j['votes'] ?? const []),
        myVote: j['myVote'],
        reactions: Map<String, int>.from(j['reactions'] ?? const {}),
        myReaction: j['myReaction'],
      );
}

class Chat {
  Chat({
    required this.id,
    required this.title,
    this.kind = ChatKind.private,
    this.contactId,
    this.pinned = false,
    this.muted = false,
    this.archived = false,
    this.verified = false,
    this.isAdmin = false,
    this.unread = 0,
    this.draft = '',
    this.memberCount = 0,
    this.description = '',
    List<Message>? messages,
  }) : messages = messages ?? [];

  final String id;
  String title, draft, description;
  final ChatKind kind;
  final String? contactId;
  bool pinned, muted, archived, verified;

  /// Whether the local user may post (matters for channels).
  final bool isAdmin;
  int unread, memberCount;
  final List<Message> messages;

  Message? get last => messages.isEmpty ? null : messages.last;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'kind': kind.name,
        'contactId': contactId,
        'pinned': pinned,
        'muted': muted,
        'archived': archived,
        'verified': verified,
        'isAdmin': isAdmin,
        'unread': unread,
        'draft': draft,
        'memberCount': memberCount,
        'description': description,
        'messages': [for (final m in messages) m.toJson()],
      };

  factory Chat.fromJson(Map<String, dynamic> j) => Chat(
        id: j['id'],
        title: j['title'],
        kind: ChatKind.values.byName(j['kind']),
        contactId: j['contactId'],
        pinned: j['pinned'] ?? false,
        muted: j['muted'] ?? false,
        archived: j['archived'] ?? false,
        verified: j['verified'] ?? false,
        isAdmin: j['isAdmin'] ?? false,
        unread: j['unread'] ?? 0,
        draft: j['draft'] ?? '',
        memberCount: j['memberCount'] ?? 0,
        description: j['description'] ?? '',
        messages: [for (final m in j['messages']) Message.fromJson(m)],
      );
}

class CallRecord {
  CallRecord({
    required this.contactId,
    required this.time,
    this.outgoing = false,
    this.missed = false,
    this.video = false,
  });
  final String contactId;
  final DateTime time;
  final bool outgoing, missed, video;

  Map<String, dynamic> toJson() => {
        'contactId': contactId,
        'time': time.toIso8601String(),
        'outgoing': outgoing,
        'missed': missed,
        'video': video,
      };

  factory CallRecord.fromJson(Map<String, dynamic> j) => CallRecord(
        contactId: j['contactId'],
        time: DateTime.parse(j['time']),
        outgoing: j['outgoing'],
        missed: j['missed'],
        video: j['video'],
      );
}
