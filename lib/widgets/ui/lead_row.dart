import 'package:flutter/material.dart';
import 'package:urbantutorsapp/theme/theme_constants.dart';

import 'basics.dart';
import 'format.dart';

/// One tuition enquiry in a list: what is needed and the fee first, then who
/// and where, then its status.
class LeadRow extends StatelessWidget {
  const LeadRow({
    super.key,
    required this.id,
    required this.course,
    required this.subject,
    required this.price,
    required this.name,
    required this.location,
    required this.onTap,
    this.board = '',
    this.mode = '',
    this.state = '',
    this.maxTutors,
    this.distanceKm,
    this.date,
    this.status,
    this.statusTone = Tone.success,
  });

  final int id;
  final String course;
  final String subject;
  final String board;
  final String price;
  final String name;
  final String location;
  final String state;
  final String mode;

  /// How many tutors may take this lead.
  final int? maxTutors;
  final double? distanceKm;
  final DateTime? date;
  final String? status;
  final Tone statusTone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall!.copyWith(color: AppColors.textMuted);
    final title = Fmt.join([subject, course]);
    final place = Fmt.place(location, state);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.page),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(title.isEmpty ? 'Lead #$id' : title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium),
                ),
                const SizedBox(width: 12),
                Text.rich(
                  TextSpan(
                    text: Fmt.rupees(price),
                    children: [TextSpan(text: '/hr', style: muted)],
                  ),
                  style: text.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              Fmt.join([Fmt.title(name), board]),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodyMedium!.copyWith(color: AppColors.textMuted),
            ),
            if (place.isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(Icons.place_outlined,
                        size: 16, color: AppColors.textFaint),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      distanceKm == null
                          ? place
                          : '${distanceKm!.toStringAsFixed(1)} km away, $place',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: muted,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (status != null)
                        StatusBadge(status!, tone: statusTone),
                      if (mode.trim().isNotEmpty) StatusBadge(mode.trim()),
                      if ((maxTutors ?? 0) > 0)
                        StatusBadge(maxTutors == 1
                            ? '1 tutor only'
                            : 'Up to $maxTutors tutors'),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(Fmt.join(['#$id', Fmt.day(date)]),
                    style: muted.copyWith(fontSize: 12)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
