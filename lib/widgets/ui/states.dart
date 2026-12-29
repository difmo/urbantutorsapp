import 'package:flutter/material.dart';
import 'package:urbantutorsapp/theme/theme_constants.dart';

/// Centred message that fills the available space and still scrolls, so
/// pull-to-refresh keeps working on empty lists.
class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
    this.onAction,
    this.actionIcon,
  });

  /// Something went wrong; offers to try again.
  const MessageView.error(
      {super.key, required String this.message, required VoidCallback onRetry})
      : icon = Icons.cloud_off_outlined,
        title = "This couldn't be loaded",
        action = 'Try again',
        actionIcon = Icons.refresh,
        onAction = onRetry;

  final IconData icon;
  final String title;
  final String? message;
  final String? action;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final label = Text(action ?? '');
    final style = OutlinedButton.styleFrom(minimumSize: const Size(0, 44));
    final body = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: AppColors.textFaint),
          const SizedBox(height: 16),
          Text(title, textAlign: TextAlign.center, style: text.titleMedium),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: text.bodyMedium!.copyWith(color: AppColors.textMuted),
            ),
          ],
          if (action != null) ...[
            const SizedBox(height: 20),
            actionIcon == null
                ? OutlinedButton(
                    onPressed: onAction, style: style, child: label)
                : OutlinedButton.icon(
                    onPressed: onAction,
                    style: style,
                    icon: Icon(actionIcon, size: 20),
                    label: label),
          ],
        ],
      ),
    );
    return LayoutBuilder(
      builder: (_, box) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(
              minHeight: box.hasBoundedHeight ? box.maxHeight : 0,
              minWidth: box.hasBoundedWidth ? box.maxWidth : 0),
          child: Center(child: body),
        ),
      ),
    );
  }
}

/// Grey outline of a list while it loads.
class LoadingList extends StatefulWidget {
  const LoadingList({super.key, this.rows = 6, this.leading = false});
  final int rows;

  /// Whether the real rows start with a picture or icon.
  final bool leading;

  @override
  State<LoadingList> createState() => _LoadingListState();
}

class _LoadingListState extends State<LoadingList>
    with SingleTickerProviderStateMixin {
  late final _fade = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _fade.value = 1;
    } else if (!_fade.isAnimating) {
      _fade.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  Widget _bar(double width, double height) => FractionallySizedBox(
        widthFactor: width,
        alignment: Alignment.centerLeft,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            color: const Color(0xFFE9ECF0),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: FadeTransition(
        opacity: Tween(begin: .45, end: 1.0).animate(_fade),
        child: ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: widget.rows,
          separatorBuilder: (_, __) => const Divider(),
          itemBuilder: (_, __) => Padding(
            padding: const EdgeInsets.all(AppSpace.page),
            child: Row(
              children: [
                if (widget.leading)
                  const Padding(
                    padding: EdgeInsets.only(right: 12),
                    child: CircleAvatar(
                        radius: 20, backgroundColor: Color(0xFFE9ECF0)),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _bar(.6, 14),
                      const SizedBox(height: 10),
                      _bar(.85, 11),
                      const SizedBox(height: 8),
                      _bar(.4, 11),
                    ],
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
