import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/format.dart';
import 'chat_common.dart';

/// What the date sheet asks for. [move] and [shift] change dates; [writeHere]
/// sets the time given to new messages.
enum DateAction { move, endOn, shift, writeHere }

typedef DateChoice = ({DateAction action, int days});

/// Options for the day [day] of a chat, opened from its date pill.
Future<DateChoice?> showDateSheet(BuildContext context, Chat c, DateTime day) {
  final now = context.store.clock();
  final count = c.messages.where((m) => daysBetween(day, m.time) == 0).length;
  return showModalBottomSheet<DateChoice>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.tg.surface,
    builder: (ctx) {
      void done(DateAction action, [int days = 0]) =>
          Navigator.pop<DateChoice>(ctx, (action: action, days: days));
      return EmojiText(
        child: SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.8),
            child: ListView(shrinkWrap: true, children: [
              SectionHeader(separatorLabel(day, now)),
              SettingsRow(
                icon: Icons.edit_calendar_outlined,
                title: "Change this day's date",
                subtitle: '$count message${count == 1 ? '' : 's'}, times stay the same',
                onTap: () => done(DateAction.move),
              ),
              SettingsRow(
                icon: Icons.add_comment_outlined,
                title: 'Write new messages on this day',
                subtitle: 'What you send next is dated here',
                onTap: () => done(DateAction.writeHere),
              ),
              const Divider(height: 8),
              const SectionHeader('Whole conversation'),
              SettingsRow(
                icon: Icons.event_repeat_outlined,
                title: 'Move conversation so it ends on…',
                subtitle: 'Now ends ${separatorLabel(c.last!.time, now)}, ${clockTime(c.last!.time)}',
                onTap: () => done(DateAction.endOn),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(21, 0, 21, 12),
                child: Wrap(spacing: 8, runSpacing: 4, children: [
                  for (final (label, days) in const [
                    ('−1 week', -7),
                    ('−1 day', -1),
                    ('+1 day', 1),
                    ('+1 week', 7),
                  ])
                    ActionChip(label: Text(label), onPressed: () => done(DateAction.shift, days)),
                ]),
              ),
            ]),
          ),
        ),
      );
    },
  );
}

/// A date picker covering the past and future; null if dismissed.
Future<DateTime?> pickDay(BuildContext context, DateTime initial) => showDatePicker(
    context: context, initialDate: initial, firstDate: DateTime(2000), lastDate: DateTime(2100));
