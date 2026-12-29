import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/controllers/coins_controller.dart';
import 'package:urbantutorsapp/controllers/lead_controller.dart';
import 'package:urbantutorsapp/controllers/my_course_controller.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

/// A student's real activity: tutor requests they posted, coin purchases and
/// purchased courses, newest first.
class StudentHistoryView extends StatefulWidget {
  const StudentHistoryView({super.key});

  @override
  State<StudentHistoryView> createState() => _StudentHistoryViewState();
}

class _Entry {
  _Entry(this.icon, this.title, this.subtitle, this.date);
  final IconData icon;
  final String title;
  final String subtitle;
  final DateTime? date;
}

class _StudentHistoryViewState extends State<StudentHistoryView> {
  late final LeadController _leads;
  late final CoinsController _coins;
  late final MyCourseController _courses;

  @override
  void initState() {
    super.initState();
    _leads = Get.isRegistered<LeadController>()
        ? Get.find<LeadController>()
        : Get.put(LeadController());
    _coins = Get.find<CoinsController>();
    _courses = Get.isRegistered<MyCourseController>()
        ? Get.find<MyCourseController>()
        : Get.put(MyCourseController());
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  Future<void> _refresh() => Future.wait(
      [_leads.fetchLeads(), _coins.fetchMyCoins(), _courses.load()]);

  @override
  Widget build(BuildContext context) {
    return PageWidth(
        child: RefreshIndicator(
      onRefresh: _refresh,
      child: Obx(() {
        final loading = _leads.isLoading.value ||
            _coins.loadingMyCoins.value ||
            _courses.isLoading.value;

        final entries = <_Entry>[
          ..._leads.studentLeads.map((l) => _Entry(
                Icons.person_search_outlined,
                'Tutor request #${l.id}',
                Fmt.join([l.subjectName, l.courseName, l.mode]),
                l.createdAt,
              )),
          ..._coins.txns.map((t) => _Entry(
                Icons.toll_outlined,
                '${Fmt.number(t.coins)} coins',
                '${Fmt.rupees(t.finalAmount)} · '
                    '${t.status == 1 ? 'Paid' : 'Not completed'}',
                t.createdAt,
              )),
          ..._courses.courses.map((c) => _Entry(
                Icons.picture_as_pdf_outlined,
                c.courseName,
                'Course for ${c.coins} coins',
                c.createdAt,
              )),
        ]..sort(
            (a, b) => (b.date ?? DateTime(0)).compareTo(a.date ?? DateTime(0)));

        if (loading && entries.isEmpty) return const LoadingList(leading: true);
        if (entries.isEmpty) {
          return const MessageView(
            icon: Icons.history,
            title: 'No activity yet',
            message: 'Tutor requests, coins and courses will be listed here.',
          );
        }
        return ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: entries.length,
          separatorBuilder: (_, __) => const Divider(indent: 56),
          itemBuilder: (_, i) {
            final e = entries[i];
            return ListTile(
              minTileHeight: 68,
              leading: Icon(e.icon),
              title:
                  Text(e.title, style: Theme.of(context).textTheme.titleSmall),
              subtitle: Text(Fmt.join([e.subtitle, Fmt.day(e.date)])),
            );
          },
        );
      }),
    ));
  }
}
