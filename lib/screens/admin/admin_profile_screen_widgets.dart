part of 'admin_profile_screen.dart';

class _EditableCircle extends StatefulWidget {
  const _EditableCircle({
    required this.size,
    required this.borderColor,
    required this.onEdit,
    this.image,
    this.fallbackChild,
    this.showEditBadge = true,
  });

  final double size;
  final Color borderColor;
  final ImageProvider? image;
  final Widget? fallbackChild;
  final VoidCallback onEdit;
  final bool showEditBadge;

  @override
  State<_EditableCircle> createState() => _EditableCircleState();
}

class _EditableCircleState extends State<_EditableCircle> {
  bool _loadFailed = false;

  @override
  void didUpdateWidget(covariant _EditableCircle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.image != widget.image) {
      _loadFailed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveImage = !_loadFailed ? widget.image : null;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        children: [
          // Avatar circle with border
          Positioned.fill(
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: widget.borderColor, width: 1),
              ),
              child: Material(
                color: Colors.transparent,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: widget.onEdit,
                  child: CircleAvatar(
                    backgroundImage: effectiveImage,
                    onBackgroundImageError: effectiveImage != null
                        ? (exception, stackTrace) {
                            debugPrint(
                                'Error loading avatar image: $exception');
                            if (mounted) setState(() => _loadFailed = true);
                          }
                        : null,
                    backgroundColor: Colors.grey.shade300,
                    child: (effectiveImage == null || _loadFailed)
                        ? widget.fallbackChild
                        : null,
                  ),
                ),
              ),
            ),
          ),
          if (widget.showEditBadge)
            Positioned(
              bottom: 4,
              right: 4,
              child: InkWell(
                onTap: widget.onEdit,
                child: CircleAvatar(
                  radius: widget.size < 80 ? 10 : 14,
                  backgroundColor: AppColors.primaryColor,
                  child: Icon(
                    Icons.camera_alt,
                    size: widget.size < 80 ? 10 : 14,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.primary,
    required this.accent,
    required this.onCoinTap,
    required this.balance,
    required this.initial,
    required this.greeting,
    required this.name,
  });

  final Color primary;
  final Color accent;
  final VoidCallback onCoinTap;
  final String balance;

  final String initial;
  final String greeting;
  final String name;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greeting,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
            ],
          ),
        ),
        InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onCoinTap,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .18),
                    borderRadius: BorderRadius.circular(22),
                    border:
                        Border.all(width: 1, color: AppColors.primaryColor)),
                child: Row(
                  children: [
                    const SizedBox(width: 6),
                    Text(
                      "$balance coins",
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
      ],
    );
  }
}

class OptionInt {
  final int id;
  final String label;
  const OptionInt(this.id, this.label);
}

/// Custom InputFormatter to force uppercase
class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return TextEditingValue(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
    );
  }
}
