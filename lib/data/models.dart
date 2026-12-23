enum ChatKind { private, group, channel, bot, saved }

enum MessageStatus { sending, sent, read, failed }

enum MessageType { text, photo, file, voice, location, contact, poll, service, video, sticker, audio }

/// How a person's status line reads.
enum Presence { online, lastSeen, recently, withinWeek, withinMonth, longAgo }

/// What the other side appears to be doing right now.
enum ActivityKind {
  typing('typing'),
  recordingVoice('recording audio'),
  recordingVideo('recording video'),
  sendingPhoto('sending a photo'),
  sendingVideo('sending a video'),
  sendingFile('sending a file'),
  choosingSticker('choosing a sticker');

  const ActivityKind(this.label);
  final String label;
}

class Contact {
  Contact({
    required this.id,
    required this.name,
    this.phone = '',
    this.username = '',
    this.bio = '',
    bool online = false,
    Presence? presence,
    this.lastSeen,
    this.photo,
    this.premium = false,
  }) : presence = presence ?? (online ? Presence.online : Presence.lastSeen);
  final String id;
  String name, phone, username, bio;
  Presence presence;
  DateTime? lastSeen;

  /// Profile picture, a [Media] reference.
  String? photo;
  bool premium;

  bool get online => presence == Presence.online;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'username': username,
        'bio': bio,
        'presence': presence.name,
        'photo': photo,
        'premium': premium,
        'lastSeen': lastSeen?.toIso8601String(),
      };

  factory Contact.fromJson(Map<String, dynamic> j) => Contact(
        id: j['id'],
        name: j['name'],
        phone: j['phone'] ?? '',
        username: j['username'] ?? '',
        bio: j['bio'] ?? '',
        online: j['online'] ?? false,
        presence: j['presence'] == null ? null : Presence.values.byName(j['presence']),
        photo: j['photo'],
        premium: j['premium'] ?? false,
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
    this.senderId,
    this.media,
    this.fileName,
    this.fileSize = 0,
    this.manualStatus = false,
    this.notDownloaded = false,
  })  : options = options ?? [],
        votes = votes ?? [],
        reactions = reactions ?? {};

  final String id;
  DateTime time;

  /// Body text; caption for photos, file name for files, question for polls.
  String text;
  bool outgoing;
  final MessageType type;
  MessageStatus status;
  String? senderName;
  String? replyToId;
  String? forwardedFrom;

  /// Contact who sent an incoming message; null for the local side.
  String? senderId;

  /// Attached file, a [Media] reference, with its original name and byte size.
  String? media, fileName;
  int fileSize;

  /// The status was chosen by the user, so nothing adjusts it.
  bool manualStatus;
  bool edited, pinned;

  /// Media shown blurred with a download button until tapped.
  bool notDownloaded;

  /// Seed for locally generated artwork and waveforms.
  final int seed;

  /// Voice, audio or video length in seconds.
  int duration;

  /// Channel post view count.
  int views;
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
        MessageType.video => text.isEmpty ? 'Video' : '📹 $text',
        MessageType.sticker => '$text Sticker',
        MessageType.audio => '🎵 ${fileName ?? 'Audio'}',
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
        'senderId': senderId,
        'media': media,
        'fileName': fileName,
        'fileSize': fileSize,
        'manualStatus': manualStatus,
        'notDownloaded': notDownloaded,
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
        senderId: j['senderId'],
        media: j['media'],
        fileName: j['fileName'],
        fileSize: j['fileSize'] ?? 0,
        manualStatus: j['manualStatus'] ?? false,
        notDownloaded: j['notDownloaded'] ?? false,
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
    this.photo,
    List<String>? memberIds,
    this.onlineCount = 0,
    this.wallpaper,
    this.autoReply = false,
    this.secret = false,
    this.asSenderId,
    this.timeCursor,
    this.addContactBar = false,
  })  : messages = messages ?? [],
        memberIds = memberIds ?? [];

  final String id;
  String title, draft, description;
  final ChatKind kind;
  final String? contactId;
  bool pinned, muted, archived, verified;

  /// Whether the local user may post (matters for channels).
  bool isAdmin;

  String? photo;

  /// Contacts in a group, and how many members show as online.
  final List<String> memberIds;
  int onlineCount;

  /// Background colour for this chat only.
  int? wallpaper;

  /// Whether the other side answers on its own.
  bool autoReply;

  /// Shown as a secret chat.
  bool secret;

  /// Which side the composer writes as; null is the local user.
  String? asSenderId;

  /// When set, the next message gets this time and the cursor advances.
  DateTime? timeCursor;

  /// Whether the "Add to Contacts" bar shows under the header.
  bool addContactBar;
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
        'photo': photo,
        'memberIds': memberIds,
        'onlineCount': onlineCount,
        'wallpaper': wallpaper,
        'autoReply': autoReply,
        'secret': secret,
        'asSenderId': asSenderId,
        'timeCursor': timeCursor?.toIso8601String(),
        'addContactBar': addContactBar,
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
        photo: j['photo'],
        memberIds: List<String>.from(j['memberIds'] ?? const []),
        onlineCount: j['onlineCount'] ?? 0,
        wallpaper: j['wallpaper'],
        autoReply: j['autoReply'] ?? false,
        secret: j['secret'] ?? false,
        asSenderId: j['asSenderId'],
        timeCursor: DateTime.tryParse(j['timeCursor'] ?? ''),
        addContactBar: j['addContactBar'] ?? false,
      );
}

class CallRecord {
  CallRecord({
    required this.contactId,
    required this.time,
    this.outgoing = false,
    this.missed = false,
    this.video = false,
    this.duration = 0,
  });
  String contactId;
  DateTime time;
  bool outgoing, missed, video;

  /// Seconds connected.
  int duration;

  Map<String, dynamic> toJson() => {
        'contactId': contactId,
        'time': time.toIso8601String(),
        'outgoing': outgoing,
        'missed': missed,
        'video': video,
        'duration': duration,
      };

  factory CallRecord.fromJson(Map<String, dynamic> j) => CallRecord(
        contactId: j['contactId'],
        time: DateTime.parse(j['time']),
        outgoing: j['outgoing'],
        missed: j['missed'],
        video: j['video'],
        duration: j['duration'] ?? 0,
      );
}

/// Whole calendar days from [a] to [b], unaffected by clock changes.
int daysBetween(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

/// The same time of day, [days] calendar days later.
DateTime addDays(DateTime t, int days) => DateTime(
    t.year, t.month, t.day + days, t.hour, t.minute, t.second, t.millisecond, t.microsecond);
