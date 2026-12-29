import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/controllers/coins_controller.dart';
import 'package:urbantutorsapp/controllers/my_course_controller.dart';
import 'package:urbantutorsapp/controllers/pay_course_controller.dart';
import 'package:urbantutorsapp/models/pay_course_models.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

/// PDF courses on sale. Used by students and tutors.
class CourseStoreView extends StatefulWidget {
  const CourseStoreView({super.key});

  @override
  State<CourseStoreView> createState() => _CourseStoreViewState();
}

class _CourseStoreViewState extends State<CourseStoreView> {
  final PayCourseController _pay = Get.isRegistered<PayCourseController>()
      ? Get.find<PayCourseController>()
      : Get.put(PayCourseController());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _pay.load());
  }

  Future<void> _preview(PayCourse c) async {
    final url = await _pay.getPreviewUrl(c);
    if (url != null) await _pay.launchUrlExternal(url);
  }

  Future<void> _buy(PayCourse c) async {
    if (c.coins > 0) {
      final balance = Get.isRegistered<CoinsController>()
          ? Get.find<CoinsController>().myCoins.value?.available
          : null;
      final sure = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Buy for ${Fmt.number(c.coins)} coins?'),
          content: Text(balance == null
              ? c.courseName
              : '${c.courseName}\n\nYou have ${Fmt.number(balance.truncate())} coins.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Buy')),
          ],
        ),
      );
      if (sure != true) return;
    }
    // The controller tells the user when either step fails.
    final result = await _pay.buy(c);
    if (!result.success) return;
    // `c.pdf` is only the free sample; ask the server for the paid file.
    final url = await _pay.getPurchasedUrl(c);
    if (url != null) await _pay.launchUrlExternal(url);
  }

  @override
  Widget build(BuildContext context) {
    return PageWidth(
      child: Obx(() {
        final courses = _pay.courses;
        if (_pay.isLoading.value && courses.isEmpty) return const LoadingList();
        if (_pay.error.isNotEmpty) {
          return MessageView.error(
              message: _pay.error.value, onRetry: _pay.load);
        }
        final buying = _pay.purchasingCourseId.value;
        final opening = _pay.openingCourseId.value;
        return RefreshIndicator(
          onRefresh: _pay.refreshNow,
          child: courses.isEmpty
              ? const MessageView(
                  icon: Icons.menu_book_outlined,
                  title: 'No courses yet',
                  message: 'New PDF courses will appear here.',
                )
              : ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: courses.length,
                  separatorBuilder: (_, __) => const Divider(),
                  itemBuilder: (_, i) {
                    final c = courses[i];
                    final busy = buying == c.id || opening == c.id;
                    return _CourseTile(
                      title: c.courseName,
                      description: c.description,
                      rating: c.rating,
                      image: '',
                      footer: Row(
                        children: [
                          Expanded(
                            child: Text(
                              c.coins <= 0
                                  ? 'Free'
                                  : '${Fmt.number(c.coins)} coins',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium!
                                  .copyWith(
                                      color: c.coins <= 0
                                          ? AppColors.success
                                          : AppColors.coin),
                            ),
                          ),
                          if ((c.pdf ?? '').isNotEmpty) ...[
                            TextButton(
                                onPressed: () => _preview(c),
                                child: const Text('Preview')),
                            const SizedBox(width: 8),
                          ],
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                                minimumSize: const Size(0, 44)),
                            onPressed: busy ? null : () => _buy(c),
                            child: Text(busy
                                ? 'Please wait…'
                                : c.coins <= 0
                                    ? 'Get'
                                    : 'Buy'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        );
      }),
    );
  }
}

/// Courses the user has bought.
class MyCoursesPage extends StatefulWidget {
  const MyCoursesPage({super.key});

  @override
  State<MyCoursesPage> createState() => _MyCoursesPageState();
}

class _MyCoursesPageState extends State<MyCoursesPage> {
  final MyCourseController _mc = Get.isRegistered<MyCourseController>()
      ? Get.find<MyCourseController>()
      : Get.put(MyCourseController());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _mc.load());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const PageBar('My courses'),
      body: PageWidth(
        child: Obx(() {
          final courses = _mc.courses;
          if (_mc.isLoading.value && courses.isEmpty) {
            return const LoadingList();
          }
          if (_mc.error.isNotEmpty) {
            return MessageView.error(
                message: _mc.error.value, onRetry: _mc.load);
          }
          final opening = _mc.openingCourseId.value;
          return RefreshIndicator(
            onRefresh: _mc.refreshNow,
            child: courses.isEmpty
                ? const MessageView(
                    icon: Icons.menu_book_outlined,
                    title: 'No courses yet',
                    message: 'Courses you buy are kept here.',
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: courses.length,
                    separatorBuilder: (_, __) => const Divider(),
                    itemBuilder: (_, i) {
                      final c = courses[i];
                      final busy = opening == c.courseId;
                      final active = c.status == 1 || c.status == 200;
                      return _CourseTile(
                        title: c.courseName,
                        description: c.description,
                        rating: c.rating,
                        image: _mc.buildImageUrl(c.image ?? ''),
                        footer: Row(
                          children: [
                            if (!active) const StatusBadge('Pending'),
                            const Spacer(),
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 44)),
                              onPressed: busy ? null : () => _mc.openCourse(c),
                              child: Text(busy ? 'Opening…' : 'Open course'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          );
        }),
      ),
    );
  }
}

class _CourseTile extends StatelessWidget {
  const _CourseTile({
    required this.title,
    required this.description,
    required this.rating,
    required this.image,
    required this.footer,
  });

  final String title;
  final String description;
  final double rating;
  final String image;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    const fallback = ColoredBox(
      color: AppColors.primarySoft,
      child: Icon(Icons.picture_as_pdf_outlined,
          color: AppColors.primaryColor, size: 26),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: image.isEmpty
                      ? fallback
                      : Image.network(image,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => fallback),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleMedium),
                    if (rating > 0)
                      Row(children: [
                        const Icon(Icons.star,
                            size: 15, color: Color(0xFFE0A100)),
                        const SizedBox(width: 3),
                        Text(rating.toStringAsFixed(1), style: text.bodySmall),
                      ]),
                    if (description.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(description.trim(),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyMedium!
                              .copyWith(color: AppColors.textMuted)),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          footer,
        ],
      ),
    );
  }
}
