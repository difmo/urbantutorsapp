import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:urbantutorsapp/theme/theme_constants.dart';

/// Profile picture, or the person's initial when there is none.
class AppAvatar extends StatelessWidget {
  const AppAvatar({super.key, required this.name, this.image, this.size = 40});

  final String name;

  /// Full URL, `data:` image or a path on the server.
  final String? image;
  final double size;

  @override
  Widget build(BuildContext context) {
    final src = (image ?? '').trim();
    final n = name.trim();
    final initial = Text(
      n.isEmpty ? '?' : n.characters.first.toUpperCase(),
      textScaler: TextScaler.noScaling,
      style: TextStyle(
        fontSize: size * .4,
        fontWeight: FontWeight.w600,
        color: AppColors.primaryColor,
      ),
    );
    Widget child = Center(child: initial);
    if (src.startsWith('data:')) {
      try {
        child = Image.memory(base64Decode(src.split(',').last),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Center(child: initial));
      } on FormatException {
        // keep the initial
      }
    } else if (src.isNotEmpty) {
      child = Image.network(
        src.startsWith('http') ? src : 'https://urbantutors.pro/$src',
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Center(child: initial),
      );
    }
    return ClipOval(
      child: ColoredBox(
        color: AppColors.primarySoft,
        child: SizedBox.square(dimension: size, child: child),
      ),
    );
  }
}

enum Tone { neutral, info, success, danger, coin }

/// Short status word on a tinted background.
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.label, {super.key, this.tone = Tone.neutral});

  final String label;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = switch (tone) {
      Tone.neutral => (AppColors.textMuted, const Color(0xFFEEF1F4)),
      Tone.info => (AppColors.primaryColor, AppColors.primarySoft),
      Tone.success => (AppColors.success, AppColors.successSoft),
      Tone.danger => (AppColors.danger, AppColors.dangerSoft),
      Tone.coin => (AppColors.coin, AppColors.coinSoft),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelMedium!.copyWith(color: fg),
      ),
    );
  }
}

/// Heading above a group of content, with an optional action on the right.
class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title,
      {super.key,
      this.action,
      this.onAction,
      this.padding = const EdgeInsets.fromLTRB(16, 24, 16, 8)});

  final String title;
  final String? action;
  final VoidCallback? onAction;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child:
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
            ),
          ),
          if (action != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 36)),
              child: Text(action!),
            ),
        ],
      ),
    );
  }
}

/// Label on the left, value on the right; used on detail pages.
class DetailRow extends StatelessWidget {
  const DetailRow(this.label, this.value,
      {super.key, this.valueColor, this.trailing});

  final String label;
  final String value;
  final Color? valueColor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme.bodyMedium!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child:
                Text(label, style: text.copyWith(color: AppColors.textMuted)),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 4,
            child: Text(
              value.trim().isEmpty ? 'Not given' : value,
              style: text.copyWith(
                fontWeight: FontWeight.w500,
                color: value.trim().isEmpty ? AppColors.textFaint : valueColor,
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// A row that opens something: icon, title, one line of help and a chevron.
class LinkRow extends StatelessWidget {
  const LinkRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;

  /// Defaults to a chevron.
  final Widget? trailing;

  /// Null shows the row as unavailable.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final off = onTap == null;
    return ListTile(
      onTap: onTap,
      minTileHeight: 64,
      leading: Icon(icon,
          size: 24, color: off ? AppColors.textFaint : AppColors.primaryColor),
      title: Text(title,
          style: Theme.of(context).textTheme.titleMedium!.copyWith(
              fontSize: 15,
              color: off ? AppColors.textMuted : AppColors.textColor)),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: trailing ??
          const Icon(Icons.chevron_right, color: AppColors.textFaint),
    );
  }
}

/// Keeps pages readable on tablets by capping and centring their width.
class PageWidth extends StatelessWidget {
  const PageWidth({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpace.maxWidth),
          child: child,
        ),
      );
}

/// Fixed area at the bottom of a page for its main action.
class ActionBar extends StatelessWidget {
  const ActionBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            // heightFactor keeps the bar as tall as its button.
            child: Align(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppSpace.maxWidth),
                child: child,
              ),
            ),
          ),
        ),
      );
}
