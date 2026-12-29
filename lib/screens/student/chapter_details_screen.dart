import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/controllers/notes_controller.dart';
import 'package:urbantutorsapp/services/notes_service.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

/// Reading page for one chapter of notes or past papers.
class ChapterDetailsScreen extends StatefulWidget {
  final int chapterId;

  /// Content type: 'Note' or 'pyq'.
  final String? type;
  const ChapterDetailsScreen({super.key, required this.chapterId, this.type});

  @override
  State<ChapterDetailsScreen> createState() => _ChapterDetailsScreenState();
}

class _ChapterDetailsScreenState extends State<ChapterDetailsScreen> {
  final NotesController _notes = Get.isRegistered<NotesController>()
      ? Get.find<NotesController>()
      : Get.put(NotesController());

  /// Set once this chapter has been asked for; until then the controller
  /// still holds the previous one.
  final _asked = false.obs;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() {
    final request = _notes.fetchChapterDetails(
        chapterId: widget.chapterId, type: widget.type);
    _asked.value = true;
    return request;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: PageBar(widget.type == 'pyq' ? 'Past papers' : 'Notes'),
      body: PageWidth(
        child: Obx(() {
          if (!_asked.value || _notes.loadingChapterDetails.value) {
            return const LoadingList(rows: 4);
          }
          if (_notes.error.value.isNotEmpty) {
            return MessageView.error(
                message: _notes.error.value, onRetry: _load);
          }
          final d = _notes.chapterDetails.value;
          final items = d.items ?? [];
          return RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
              children: [
                Text(Fmt.join([d.boardName, d.className, d.subjectName]),
                    style: text.bodySmall),
                const SizedBox(height: 4),
                Text((d.chapterName ?? '').isEmpty ? 'Chapter' : d.chapterName!,
                    style: text.headlineSmall),
                if (items.isEmpty)
                  const MessageView(
                    icon: Icons.hourglass_empty,
                    title: 'Nothing here yet',
                    message: 'This chapter has no content so far.',
                  ),
                for (final it in items) ...[
                  const SizedBox(height: 28),
                  if (it.heading.isNotEmpty) ...[
                    Text(it.heading, style: text.titleLarge),
                    const SizedBox(height: 8),
                  ],
                  if (NotesService.buildImageUrl(it.image).isNotEmpty) ...[
                    _Figure(NotesService.buildImageUrl(it.image)),
                    const SizedBox(height: 12),
                  ],
                  if (it.content.isNotEmpty)
                    SelectableText(it.content,
                        style: text.bodyLarge!.copyWith(height: 1.6)),
                ],
              ],
            ),
          );
        }),
      ),
    );
  }
}

/// A picture shown whole; tapping it opens it full screen to zoom.
class _Figure extends StatelessWidget {
  const _Figure(this.url);
  final String url;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Picture, tap to zoom',
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => Scaffold(
              backgroundColor: Colors.black,
              appBar: AppBar(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                shape: const Border(),
              ),
              body: InteractiveViewer(
                maxScale: 5,
                child: Center(child: Image.network(url)),
              ),
            ),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            url,
            width: double.infinity,
            fit: BoxFit.fitWidth,
            errorBuilder: (_, __, ___) => Container(
              height: 120,
              color: AppColors.backgroundColor,
              alignment: Alignment.center,
              child: const Text('Picture unavailable',
                  style: TextStyle(color: AppColors.textMuted)),
            ),
          ),
        ),
      ),
    );
  }
}
