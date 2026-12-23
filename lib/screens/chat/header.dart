import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../../theme/tg_theme.dart';
import 'chat_common.dart';

/// Height of the header pills.
const headerHeight = 44.0;

/// The floating top of a chat: a row of pills over the wallpaper, with any
/// bars (pinned message, add to contacts) under it.
class ChatHeader extends StatelessWidget {
  const ChatHeader({super.key, required this.row, this.bars = const []});
  final List<Widget> row;
  final List<Widget> bars;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: (isDark(context) ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(statusBarColor: Colors.transparent),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 1, 6, 0),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: row),
              ),
              for (final bar in bars)
                Padding(padding: const EdgeInsets.fromLTRB(1, 7, 1, 0), child: bar),
            ]),
          ),
        ),
      );
}

/// A pill holding one or more header buttons.
class HeaderButtons extends StatelessWidget {
  const HeaderButtons({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: headerHeight, minWidth: headerHeight),
        child: FloatingPill(
          child: IconButtonTheme(
            data: IconButtonThemeData(
              style: IconButton.styleFrom(
                foregroundColor: context.tg.actionBarText,
                disabledForegroundColor: context.tg.secondaryText.withValues(alpha: 0.4),
                minimumSize: const Size(40, headerHeight),
                padding: const EdgeInsets.all(8),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
            child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: children),
          ),
        ),
      );
}

/// A bar under the header: pinned message or "Add to Contacts".
class HeaderBar extends StatelessWidget {
  const HeaderBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => FloatingPill(radius: 20, child: child);
}

/// Reports its child's height after layout.
class MeasureHeight extends SingleChildRenderObjectWidget {
  const MeasureHeight({super.key, required this.onChange, super.child});
  final ValueChanged<double> onChange;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMeasure(onChange);

  @override
  void updateRenderObject(BuildContext context, covariant RenderObject renderObject) =>
      (renderObject as _RenderMeasure).onChange = onChange;
}

class _RenderMeasure extends RenderProxyBox {
  _RenderMeasure(this.onChange);
  ValueChanged<double> onChange;
  double? _last;

  @override
  void performLayout() {
    super.performLayout();
    final height = size.height;
    if (height == _last) return;
    _last = height;
    WidgetsBinding.instance.addPostFrameCallback((_) => onChange(height));
  }
}
