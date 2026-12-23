import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';

/// Profile header: a large centred avatar that shrinks into the action bar.
class ProfileHeader extends SliverPersistentHeaderDelegate {
  ProfileHeader({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.topPadding,
    this.icon,
    this.verified = false,
    this.premium = false,
    this.actions = const [],
    this.onAvatarTap,
  });
  final VoidCallback? onAvatarTap;
  final String id, name, subtitle;
  final double topPadding;
  final IconData? icon;
  final bool verified, premium;
  final List<Widget> actions;

  @override
  double get minExtent => topPadding + kToolbarHeight;
  @override
  double get maxExtent => topPadding + 220;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final c = context.tg;
    final t = (shrinkOffset / (maxExtent - minExtent)).clamp(0.0, 1.0);
    return ColoredBox(
      color: c.actionBar,
      child: LayoutBuilder(builder: (context, box) {
        final width = box.maxWidth;
        final size = lerpDouble(90, 42, t)!;
        // Stays put while a sheet or dialog is above this screen.
        final canPop = ModalRoute.of(context)?.impliesAppBarDismissal ?? false;
        final left = canPop ? 54.0 : 16.0;
        final textLeft = lerpDouble(16, left + 54, t)!;
        final textRight = lerpDouble(16, actions.length * 48.0 + 4, t)!;
        final align = Alignment.lerp(Alignment.center, Alignment.centerLeft, t)!;
        return Stack(children: [
          Positioned(
            left: lerpDouble((width - 90) / 2, left, t),
            top: topPadding + lerpDouble(36, 7, t)!,
            child: Semantics(
              button: onAvatarTap != null,
              label: onAvatarTap == null ? null : 'Edit photo and name',
              child: GestureDetector(
                key: const ValueKey('profile-avatar'),
                onTap: onAvatarTap,
                child: Avatar(id: id, name: name, size: size, icon: icon),
              ),
            ),
          ),
          Positioned(
            left: textLeft,
            right: textRight,
            top: topPadding + lerpDouble(138, 6, t)!,
            child: Column(children: [
              Align(
                alignment: align,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Flexible(
                    child: Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(fontSize: lerpDouble(22, 18, t), fontWeight: FontWeight.w500, color: c.actionBarText)),
                  ),
                  if (premium)
                    Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: Icon(Icons.star_rounded, size: 19, color: c.accent, semanticLabel: 'Premium')),
                  if (verified) Padding(padding: const EdgeInsets.only(left: 4), child: Icon(Icons.verified, size: 18, color: c.accent)),
                ]),
              ),
              Align(
                alignment: align,
                child: Text(subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(fontSize: lerpDouble(14, 13, t), color: c.actionBarSubtitle)),
              ),
            ]),
          ),
          if (canPop) Positioned(left: 4, top: topPadding + 4, child: const BackButton()),
          Positioned(right: 4, top: topPadding + 4, child: Row(children: actions)),
        ]);
      }),
    );
  }

  @override
  bool shouldRebuild(ProfileHeader old) => true;
}
