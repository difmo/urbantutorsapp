import 'package:flutter/material.dart';
import 'package:urbantutorsapp/utils/support_contact.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

/// Rates the app and hands the review to the user's email app.
class ReviewTutor extends StatefulWidget {
  const ReviewTutor({super.key});
  @override
  State<ReviewTutor> createState() => _ReviewTutorState();
}

class _ReviewTutorState extends State<ReviewTutor> {
  static const _words = ['Poor', 'Fair', 'Good', 'Very good', 'Excellent'];

  final _review = TextEditingController();
  int _rating = 0;
  bool _posting = false;
  String? _ratingError;
  String? _reviewError;

  @override
  void dispose() {
    _review.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    final review = _review.text.trim();
    setState(() {
      _ratingError = _rating == 0 ? 'Please choose from 1 to 5 stars' : null;
      _reviewError =
          review.length < 10 ? 'Please write at least 10 characters' : null;
    });
    if (_ratingError != null || _reviewError != null) return;

    FocusScope.of(context).unfocus();
    setState(() => _posting = true);
    final sent = await SupportContact.compose(
      subject: 'App review: $_rating/5 stars',
      body: 'Rating: $_rating/5\n\n$review',
    );
    if (!mounted) return;
    setState(() {
      _posting = false;
      if (sent) _rating = 0;
    });
    if (sent) _review.clear();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(sent
          ? 'Your email app is open. Tap Send to deliver your review.'
          : 'No email app found. Please write to ${SupportContact.email}.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: const PageBar('Write a review'),
      body: PageWidth(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
          children: [
            Text('How is Urban Tutors working for you?',
                style: text.titleLarge),
            const SizedBox(height: 12),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    tooltip: '$i of 5: ${_words[i - 1]}',
                    iconSize: 34,
                    padding: const EdgeInsets.all(6),
                    onPressed: () => setState(() {
                      _rating = i;
                      _ratingError = null;
                    }),
                    icon: Icon(i <= _rating ? Icons.star : Icons.star_border,
                        color: i <= _rating
                            ? const Color(0xFFE0A100)
                            : AppColors.textFaint),
                  ),
                if (_rating > 0)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(_words[_rating - 1], style: text.titleSmall),
                  ),
              ],
            ),
            if (_ratingError != null)
              Text(_ratingError!,
                  style: text.bodySmall!.copyWith(color: AppColors.danger)),
            const SizedBox(height: 20),
            TextField(
              controller: _review,
              minLines: 5,
              maxLines: 10,
              maxLength: 1000,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) {
                if (_reviewError != null) setState(() => _reviewError = null);
              },
              decoration: InputDecoration(
                labelText: 'Your review',
                alignLabelWithHint: true,
                errorText: _reviewError,
              ),
            ),
            const SizedBox(height: 16),
            SubmitButton('Continue in email', onPressed: _post, busy: _posting),
          ],
        ),
      ),
    );
  }
}
