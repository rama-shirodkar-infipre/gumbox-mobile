import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'icons.dart';
import 'theme.dart';


part 'widgets_extras.dart';

/// Sticky white top bar mirroring `.top` / `.top-inner` in Gumbox_UI_Source.
class GumboxTopBar extends StatelessWidget {
  const GumboxTopBar({
    super.key,
    required this.roleLabel,
    required this.onHelpTap,
    this.onBrandTap,
    this.unreadCount = 0,
    this.onNotificationsTap,
  });

  final String roleLabel;
  final VoidCallback onHelpTap;
  final VoidCallback? onBrandTap;
  final int unreadCount;
  final VoidCallback? onNotificationsTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: GumboxColors.white,
        border: Border(bottom: BorderSide(color: GumboxColors.line)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                InkWell(
                  onTap: onBrandTap,
                  borderRadius: BorderRadius.circular(10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.rotate(
                        angle: -9 * math.pi / 180,
                        child: Container(
                          width: 31,
                          height: 31,
                          decoration: BoxDecoration(
                            color: GumboxColors.leaf,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Center(
                            child: SizedBox(
                              width: 13,
                              height: 13,
                              child: Wrap(
                                spacing: 3,
                                runSpacing: 3,
                                children: List.generate(
                                  4,
                                  (_) => Container(
                                    width: 5,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      color: GumboxColors.lime,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 9),
                      const Text(
                        'gumbox',
                        style: TextStyle(
                          color: GumboxColors.brandInk,
                          fontSize: 27,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -2.0,
                          height: 1,
                        ),
                      ),
                      const Text(
                        '.',
                        style: TextStyle(
                          color: GumboxColors.brandDot,
                          fontSize: 27,
                          fontWeight: FontWeight.w800,
                          height: 1,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    roleLabel,
                    style: const TextStyle(
                      color: GumboxColors.muted,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (onNotificationsTap != null) ...[
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      SizedBox(
                        width: 40,
                        height: 40,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          tooltip: 'Notifications',
                          onPressed: onNotificationsTap,
                          icon: const Icon(
                            Icons.notifications_none,
                            color: GumboxColors.leaf,
                            size: 22,
                          ),
                        ),
                      ),
                      if (unreadCount > 0)
                        Positioned(
                          right: 6,
                          top: 6,
                          child: Container(
                            width: 9,
                            height: 9,
                            decoration: const BoxDecoration(
                              color: GumboxColors.brandDot,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 4),
                ],
                SizedBox(
                  width: 44,
                  height: 44,
                  child: Material(
                    color: GumboxColors.helpBg,
                    shape: const CircleBorder(
                      side: BorderSide(color: GumboxColors.helpBorder),
                    ),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onHelpTap,
                      child: const Center(
                        child: Text(
                          '?',
                          style: TextStyle(
                            color: GumboxColors.leaf,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Fixed 4-tab mobile bottom nav mirroring `.mobile-nav`.
class GumboxBottomNav extends StatelessWidget {
  const GumboxBottomNav({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
  });

  final List<(String icon, String label)> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: GumboxColors.white,
        border: Border(top: BorderSide(color: GumboxColors.line)),
        boxShadow: [GumboxColors.navShadow],
      ),
      child: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.center,
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(7, 5, 7, 6),
              child: Row(
                children: [
                  for (var i = 0; i < items.length; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 1.5),
                        child: Material(
                          color: i == selectedIndex
                              ? GumboxColors.navActiveBg
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(11),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(11),
                            onTap: () => onSelect(i),
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 51),
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  GumboxIcon(
                                    items[i].$1,
                                    size: 21,
                                    color: i == selectedIndex
                                        ? GumboxColors.leaf
                                        : GumboxColors.muted,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    items[i].$2,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: i == selectedIndex
                                          ? GumboxColors.leaf
                                          : GumboxColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Panel / Card mirroring `.phone-frame .panel` and `.card`.
class GumboxPanel extends StatelessWidget {
  const GumboxPanel({
    super.key,
    required this.child,
    this.dark = false,
    this.padding = const EdgeInsets.all(14),
    this.borderRadius = 13,
  });

  final Widget child;
  final bool dark;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: dark ? GumboxColors.leaf : GumboxColors.white,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: dark ? GumboxColors.leaf : GumboxColors.line,
        ),
        boxShadow: const [GumboxColors.cardShadow],
      ),
      child: child,
    );
  }
}

class GumboxHeroCard extends StatelessWidget {
  const GumboxHeroCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
    this.borderRadius = 17,
    this.glowAlignment = Alignment.bottomRight,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Alignment glowAlignment;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: RadialGradient(
          center: glowAlignment,
          radius: 1.25,
          colors: const [GumboxColors.greenGlow, GumboxColors.leaf],
        ),
        boxShadow: const [GumboxColors.cardShadow],
      ),
      child: child,
    );
  }
}

class GumboxPageTitle extends StatelessWidget {
  const GumboxPageTitle({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
  });

  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            eyebrow.toUpperCase(),
            style: const TextStyle(
              color: GumboxColors.leaf2,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: const TextStyle(
              fontSize: 31,
              height: 1.06,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.3,
              color: GumboxColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 14.5,
              height: 1.45,
              color: GumboxColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class GumboxTileIcon extends StatelessWidget {
  const GumboxTileIcon(
    this.iconName, {
    super.key,
    this.size = 36,
    this.iconSize = 20,
    this.background,
  });

  final String iconName;
  final double size;
  final double iconSize;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? GumboxColors.categoryTileColor(iconName),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Center(
        child: GumboxIcon(
          iconName,
          size: iconSize,
          color: GumboxColors.tileInk,
        ),
      ),
    );
  }
}

enum GumboxPillTone { normal, warm, red, light }

class GumboxPill extends StatelessWidget {
  const GumboxPill(
    this.label, {
    super.key,
    this.tone = GumboxPillTone.normal,
  });

  final String label;
  final GumboxPillTone tone;

  static GumboxPillTone toneForStatus(String status) {
    return switch (status.toUpperCase()) {
      'UNMATCHED' || 'REVIEW' || 'PAYMENT' || 'PENDING' => GumboxPillTone.warm,
      'REJECTED' || 'CANCELLED' || 'CHANGES_REQUESTED' || 'NO_SHOW' =>
        GumboxPillTone.red,
      _ => GumboxPillTone.normal,
    };
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      GumboxPillTone.warm => (GumboxColors.pillWarmBg, GumboxColors.pillWarmInk),
      GumboxPillTone.red => (GumboxColors.pillRedBg, GumboxColors.pillRedInk),
      GumboxPillTone.light => (GumboxColors.lime, GumboxColors.pillLightInk),
      GumboxPillTone.normal => (GumboxColors.pillBg, GumboxColors.pillInk),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          height: 1.15,
        ),
      ),
    );
  }
}

class GumboxEmpty extends StatelessWidget {
  const GumboxEmpty(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: GumboxColors.soft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: const TextStyle(color: GumboxColors.muted, fontSize: 14.5),
      ),
    );
  }
}

class GumboxField extends StatelessWidget {
  const GumboxField({
    super.key,
    required this.label,
    required this.child,
  });

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: GumboxColors.ink,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

enum GumboxButtonVariant { primary, secondary, light, danger }

class GumboxButton extends StatelessWidget {
  const GumboxButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = GumboxButtonVariant.primary,
    this.compact = false,
    this.fullWidth = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final GumboxButtonVariant variant;
  final bool compact;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = switch (variant) {
      GumboxButtonVariant.primary => (
          GumboxColors.leaf,
          GumboxColors.white,
          GumboxColors.leaf,
        ),
      GumboxButtonVariant.secondary => (
          GumboxColors.white,
          GumboxColors.leaf,
          GumboxColors.secondaryBorder,
        ),
      GumboxButtonVariant.light => (
          GumboxColors.lime,
          GumboxColors.limeInk,
          GumboxColors.lime,
        ),
      GumboxButtonVariant.danger => (
          GumboxColors.white,
          GumboxColors.dangerInk,
          GumboxColors.dangerBorder,
        ),
    };

    final btn = OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        disabledBackgroundColor: bg.withValues(alpha: 0.6),
        disabledForegroundColor: fg.withValues(alpha: 0.7),
        side: BorderSide(color: border),
        minimumSize: Size(0, compact ? 38 : 44),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 15,
          vertical: compact ? 6 : 10,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: TextStyle(
          fontSize: compact ? 13 : 14.5,
          fontWeight: FontWeight.w700,
        ),
      ),
      child: Text(label, textAlign: TextAlign.center),
    );
    return fullWidth ? SizedBox(width: double.infinity, child: btn) : btn;
  }
}

