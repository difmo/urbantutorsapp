import 'package:flutter/material.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

/// What Pro membership gives a tutor, with the button to choose a plan.
class ProOffer extends StatelessWidget {
  const ProOffer({super.key, required this.busy, required this.onBuy});
  final bool busy;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget benefit(IconData icon, String title, String detail) => Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: AppColors.primaryColor),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: text.titleMedium),
                    Text(detail, style: text.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        );
    return PageWidth(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
        children: [
          Text('Reach students directly', style: text.headlineMedium),
          const SizedBox(height: 8),
          Text('Pro membership opens up the students around you.',
              style: text.bodyLarge!.copyWith(color: AppColors.textMuted)),
          const SizedBox(height: 28),
          benefit(Icons.near_me_outlined, 'Students near you',
              'See who is looking for a tutor and call them'),
          benefit(Icons.trending_up, 'Top listing',
              'Your profile is shown above others'),
          benefit(Icons.phone_outlined, 'Visible phone number',
              'Students can reach you for one year'),
          const SizedBox(height: 12),
          SubmitButton('See plans', onPressed: onBuy, busy: busy),
          const SizedBox(height: 12),
          Text('Plans are paid with coins. You confirm the price first.',
              textAlign: TextAlign.center, style: text.bodySmall),
        ],
      ),
    );
  }
}
