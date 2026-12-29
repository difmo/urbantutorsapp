import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/controllers/notes_controller.dart';
import 'package:urbantutorsapp/screens/controllers/masterdata_controller.dart';
import 'package:urbantutorsapp/screens/student/chapter_details_screen.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

/// Pick a board, class and subject, then open a chapter. [type] is 'pyq' for
/// past papers, anything else means notes.
class NotesBrowser extends StatefulWidget {
  const NotesBrowser({super.key, this.type});
  final String? type;

  @override
  State<NotesBrowser> createState() => _NotesBrowserState();
}

class _NotesBrowserState extends State<NotesBrowser> {
  final MasterDataController _md = Get.find<MasterDataController>();
  final NotesController _notes = Get.put(NotesController());

  int? _boardId;
  int? _classId;
  int? _subjectId;

  void _pickBoard(int? id) {
    if (id == null) return;
    setState(() {
      _boardId = id;
      _classId = _subjectId = null;
    });
    _notes.fetchClasses(boardId: id, type: widget.type);
  }

  void _pickClass(int? id) {
    if (id == null) return;
    setState(() {
      _classId = id;
      _subjectId = null;
    });
    _notes.fetchSubjects(boardId: _boardId!, classId: id, type: widget.type);
  }

  void _pickSubject(int? id) {
    if (id == null) return;
    setState(() => _subjectId = id);
    _loadChapters();
  }

  Future<void> _loadChapters() => _notes.fetchChapters(
        subjectId: _subjectId!,
        boardId: _boardId,
        classId: _classId,
        type: widget.type,
      );

  @override
  Widget build(BuildContext context) {
    return PageWidth(
      child: Obx(() {
        final data = _md.masterData.value?.data;
        final noteBoards = data?.boardNotePyq ?? [];
        final boards =
            noteBoards.isNotEmpty ? noteBoards : (data?.boardLead ?? []);
        final classes = _notes.classes.toList();
        final subjects = _notes.subjects.toList();
        return ListView(
          padding: const EdgeInsets.only(top: 20, bottom: 24),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
              child: Column(
                children: [
                  _Picker(
                    label: 'Board',
                    value: _boardId,
                    options: {for (final b in boards) b.boardId: b.boardLabel},
                    onChanged: _pickBoard,
                  ),
                  const SizedBox(height: 14),
                  _Picker(
                    label: 'Class',
                    value: _classId,
                    loading: _notes.loadingClasses.value,
                    options: {for (final c in classes) c.classId: c.className},
                    onChanged: _boardId == null ? null : _pickClass,
                  ),
                  const SizedBox(height: 14),
                  _Picker(
                    label: 'Subject',
                    value: _subjectId,
                    loading: _notes.loadingSubjects.value,
                    options: {
                      for (final s in subjects) s.subjectId: s.subjectName
                    },
                    onChanged: _classId == null ? null : _pickSubject,
                  ),
                ],
              ),
            ),
            ..._chapters(),
          ],
        );
      }),
    );
  }

  List<Widget> _chapters() {
    final papers = widget.type == 'pyq';
    if (_subjectId == null) {
      return [
        MessageView(
          icon: papers ? Icons.quiz_outlined : Icons.description_outlined,
          title: papers ? 'Find past papers' : 'Find notes',
          message: 'Choose a board, class and subject to see the chapters.',
        ),
      ];
    }
    if (_notes.loadingChapters.value) return const [LoadingList(rows: 4)];
    if (_notes.error.value.isNotEmpty) {
      return [
        MessageView.error(message: _notes.error.value, onRetry: _loadChapters),
      ];
    }
    final chapters = _notes.chapters;
    if (chapters.isEmpty) {
      return const [
        MessageView(
          icon: Icons.hourglass_empty,
          title: 'No chapters yet',
          message: 'Nothing has been added for this subject so far.',
        ),
      ];
    }
    return [
      const SectionHeading('Chapters'),
      for (final (i, c) in chapters.indexed) ...[
        if (i > 0) const Divider(indent: 16),
        ListTile(
          minTileHeight: 56,
          title: Text(c.chapterName),
          trailing: const Icon(Icons.chevron_right, color: AppColors.textFaint),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChapterDetailsScreen(
                  chapterId: c.chapterId, type: widget.type),
            ),
          ),
        ),
      ],
    ];
  }
}

class _Picker extends StatelessWidget {
  const _Picker({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.loading = false,
  });

  final String label;
  final int? value;
  final Map<int, String> options;

  /// Null until the choice above it has been made.
  final ValueChanged<int?>? onChanged;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<int>(
      // A new list or cleared choice needs a fresh field.
      key: ValueKey((value, options.length, loading)),
      isExpanded: true,
      initialValue: options.containsKey(value) ? value : null,
      decoration: InputDecoration(
        labelText: loading ? 'Loading ${label.toLowerCase()}…' : label,
        suffixIcon: loading
            ? const Padding(
                padding: EdgeInsets.all(15),
                child: SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2)),
              )
            : null,
      ),
      items: [
        for (final e in options.entries)
          DropdownMenuItem(
              value: e.key,
              child: Text(e.value, overflow: TextOverflow.ellipsis)),
      ],
      onChanged: loading ? null : onChanged,
    );
  }
}
