import 'models.dart';

/// Fictional demo data. Nothing here comes from a real account.
({List<Contact> contacts, List<Chat> chats, List<CallRecord> calls}) seedData(
    DateTime now) {
  DateTime ago(int minutes) => now.subtract(Duration(minutes: minutes));
  var n = 0;
  Message msg(int minutes, String text,
          {bool out = false,
          MessageType type = MessageType.text,
          String? sender,
          String? from,
          int seed = 0,
          int duration = 0,
          int views = 0,
          List<String>? options,
          List<int>? votes,
          Map<String, int>? reactions,
          MessageStatus status = MessageStatus.read}) =>
      Message(
          id: 's${n++}',
          time: ago(minutes),
          text: text,
          outgoing: out,
          type: type,
          senderName: sender,
          senderId: from,
          seed: seed,
          duration: duration,
          views: views,
          options: options,
          votes: votes,
          reactions: reactions,
          status: status);

  final contacts = [
    Contact(id: 'c1', name: 'Alice Morgan', phone: '+1 555 0101', username: 'alicem', bio: 'Coffee first.', online: true),
    Contact(id: 'c2', name: 'Ben Carter', phone: '+1 555 0102', username: 'bencarter', lastSeen: ago(12)),
    Contact(id: 'c3', name: 'Clara Weiss', phone: '+1 555 0103', username: 'claraw', lastSeen: ago(190)),
    Contact(id: 'c4', name: 'Daniel Okafor', phone: '+1 555 0104', online: true),
    Contact(id: 'c5', name: 'Elena Rossi', phone: '+1 555 0105', username: 'elenar', lastSeen: ago(2900)),
    Contact(id: 'c6', name: 'Farid Haddad', phone: '+1 555 0106', lastSeen: ago(50)),
  ];

  final chats = [
    Chat(id: 'saved', title: 'Saved Messages', kind: ChatKind.saved, pinned: true, messages: [
      msg(4000, 'Packing list: charger, passport, headphones', out: true),
    ]),
    Chat(id: 'h1', title: 'Alice Morgan', contactId: 'c1', pinned: true, unread: 2, messages: [
      msg(1500, 'Are we still on for Saturday?'),
      msg(1495, 'Yes! I booked the table for 7.', out: true),
      msg(1490, 'Perfect 🎉', reactions: {'👍': 1}),
      msg(40, '', type: MessageType.photo, seed: 4),
      msg(38, 'Look at this view', reactions: {'❤️': 1}),
      msg(35, 'That is gorgeous. Where is it?', out: true),
      msg(8, '', type: MessageType.voice, duration: 14, seed: 9),
      msg(2, 'Call me when you get a minute'),
    ]),
    Chat(id: 'g1', title: 'Weekend Hikers', kind: ChatKind.group, memberCount: 24, memberIds: ['c2', 'c3', 'c4'], onlineCount: 3, unread: 5, muted: true, description: 'Trails, weather and snacks.', messages: [
      msg(300, 'Weather looks good for Sunday', sender: 'Ben Carter', from: 'c2'),
      msg(280, 'Which trail?', sender: 'Clara Weiss', from: 'c3'),
      msg(270, 'Where should we go?', sender: 'Ben Carter', from: 'c2', type: MessageType.poll, options: ['Ridge loop', 'Lake path', 'Old quarry'], votes: [6, 9, 2]),
      msg(95, 'route-map.pdf', sender: 'Daniel Okafor', from: 'c4', type: MessageType.file),
      msg(20, 'I can drive four people', sender: 'Daniel Okafor', from: 'c4'),
    ]),
    Chat(id: 'ch1', title: 'Daily Science', kind: ChatKind.channel, memberCount: 18400, verified: true, description: 'One interesting fact a day.', messages: [
      msg(1600, 'Octopuses have three hearts.', views: 48200, reactions: {'🔥': 214, '👍': 530}),
      msg(160, 'A day on Venus is longer than its year.', type: MessageType.photo, seed: 11, views: 12100, reactions: {'🤯': 98}),
    ]),
    Chat(id: 'h2', title: 'Ben Carter', contactId: 'c2', messages: [
      msg(520, 'Can you send me the slides?'),
      msg(500, 'Sent them just now', out: true),
      msg(480, 'quarterly-review.pptx', out: true, type: MessageType.file, status: MessageStatus.sent),
    ]),
    Chat(id: 'h3', title: 'Clara Weiss', contactId: 'c3', draft: 'About tomorrow', messages: [
      msg(2000, 'See you at the studio'),
    ]),
    Chat(id: 'b1', title: 'Reminder Bot', kind: ChatKind.bot, muted: true, messages: [
      msg(3000, 'Send me a time and I will remind you.'),
    ]),
    Chat(id: 'h4', title: 'Elena Rossi', contactId: 'c5', messages: [
      msg(11000, 'Happy birthday!! 🥳', out: true),
      msg(10900, 'Thank you so much!'),
    ]),
    Chat(id: 'h5', title: 'Farid Haddad', contactId: 'c6', archived: true, messages: [
      msg(30000, 'Invoice attached'),
    ]),
  ];

  final calls = [
    CallRecord(contactId: 'c1', time: ago(90), outgoing: true),
    CallRecord(contactId: 'c2', time: ago(1600), missed: true),
    CallRecord(contactId: 'c4', time: ago(4500), video: true),
  ];
  return (contacts: contacts, chats: chats, calls: calls);
}
