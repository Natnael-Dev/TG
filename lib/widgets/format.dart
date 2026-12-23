import '../data/models.dart';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String clockTime(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

/// Chat-list timestamp: time today, weekday this week, otherwise date.
String listTime(DateTime t, DateTime now) {
  final days = _day(now).difference(_day(t)).inHours / 24;
  if (days.round() == 0) return clockTime(t);
  if (days > 0 && days < 7) return _days[t.weekday - 1];
  if (t.year == now.year) return '${_months[t.month - 1]} ${t.day}';
  return '${t.day.toString().padLeft(2, '0')}.${t.month.toString().padLeft(2, '0')}.${t.year % 100}';
}

/// Date pill between message groups.
String dayLabel(DateTime t, DateTime now) {
  final days = (_day(now).difference(_day(t)).inHours / 24).round();
  if (days == 0) return 'Today';
  if (days == 1) return 'Yesterday';
  final base = '${_months[t.month - 1]} ${t.day}';
  return t.year == now.year ? base : '$base, ${t.year}';
}

String lastSeen(DateTime? t, DateTime now) {
  if (t == null) return 'last seen recently';
  final d = now.difference(t);
  if (d.inMinutes < 1) return 'last seen just now';
  if (d.inMinutes < 60) return 'last seen ${d.inMinutes} minute${d.inMinutes == 1 ? '' : 's'} ago';
  if (d.inHours < 24) return 'last seen ${d.inHours} hour${d.inHours == 1 ? '' : 's'} ago';
  return 'last seen ${listTime(t, now)}';
}

String compactCount(int n) {
  if (n < 1000) return '$n';
  final v = n < 1000000 ? n / 1000 : n / 1000000;
  final s = v.toStringAsFixed(1);
  return '${s.endsWith('.0') ? s.substring(0, s.length - 2) : s}${n < 1000000 ? 'K' : 'M'}';
}

String durationLabel(int seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

/// Status line under a person's name.
String presenceText(Contact? c, DateTime now) => switch (c?.presence) {
      null => 'last seen recently',
      Presence.online => 'online',
      Presence.lastSeen => lastSeen(c!.lastSeen, now),
      Presence.recently => 'last seen recently',
      Presence.withinWeek => 'last seen within a week',
      Presence.withinMonth => 'last seen within a month',
      Presence.longAgo => 'last seen a long time ago',
    };
