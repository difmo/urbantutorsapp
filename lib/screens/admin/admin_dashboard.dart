import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:urbantutorsapp/controllers/coins_controller.dart';
import 'package:urbantutorsapp/controllers/lead_controller.dart';
import 'package:urbantutorsapp/controllers/profile_update_controller.dart';

import 'package:urbantutorsapp/models/lead__model.dart';

import 'package:urbantutorsapp/screens/admin/create_lead_screen.dart';
import 'package:urbantutorsapp/screens/admin/lead_details_screen.dart'
    as details;
import 'package:urbantutorsapp/screens/admin/add_tutor_admin.dart';
import 'package:urbantutorsapp/screens/admin/history_admin.dart';
import 'package:urbantutorsapp/screens/admin/promot_admin.dart';

import 'package:urbantutorsapp/screens/tutor/tutor_coins_screen.dart';
import 'package:urbantutorsapp/widgets/admin_drawer.dart';
import 'package:urbantutorsapp/screens/admin/admin_profile_screen.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final TabController _tabController;

  final LeadController leadController = Get.put(LeadController());

  late final CoinsController _coins;
  late final ProfileUpdateController _p;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    leadController.fetchLeads();

    _tabController = TabController(length: 3, vsync: this);

    _coins = Get.isRegistered<CoinsController>()
        ? Get.find<CoinsController>()
        : Get.put(CoinsController());
    _coins.refreshAll();

    _p = Get.isRegistered<ProfileUpdateController>()
        ? Get.find<ProfileUpdateController>()
        : Get.put(ProfileUpdateController());
    _p.fetchProfileForAdmin();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      leadController.fetchLeads();
    }
  }

  Future<void> _refreshLeads() => leadController.fetchLeads();

  static bool _isGrabbed(StudentLead l) => l.status == 2;
  static bool _isDeclined(StudentLead l) => l.status == 3;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final prof = _p.adminProfileData.value;
      return Scaffold(
        endDrawer: const Admindrawer(),
        appBar: AccountBar(
          name: pickName([prof?.tutorburoName, StorageService.cachedUserName],
              fallback: 'Bureau'),
          image: prof?.profilePicture,
          onProfileTap: () => _openPage(const AdminProfileScreen()),
          onCoinTap: () => _openPage(const TutorCoinsScreen()),
        ),
        body: Column(
          children: [
            TabBar(
              controller: _tabController,
              tabs: const [
                Tab(text: 'All leads'),
                Tab(text: 'Grabbed'),
                Tab(text: 'Declined'),
              ],
            ),
            Expanded(
              child: PageWidth(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _leadList(
                      (l) => true,
                      MessageView(
                        icon: Icons.post_add_outlined,
                        title: 'Post your first lead',
                        message:
                            'Tutors near the student will see it. Please post genuine leads only.',
                        action: 'Add lead',
                        onAction: () => _openPage(const CreateLeadScreen()),
                      ),
                    ),
                    _leadList(
                      _isGrabbed,
                      const MessageView(
                        icon: Icons.handshake_outlined,
                        title: 'No grabbed leads yet',
                        message: 'Leads that a tutor takes show up here.',
                      ),
                    ),
                    _leadList(
                      _isDeclined,
                      const MessageView(
                        icon: Icons.block,
                        title: 'No declined leads',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: AppNavBar(
          index: 0,
          onTap: (i) {
            switch (i) {
              case 1:
                _openPage(const AddTutorAdmin());
              case 2:
                _openPage(const CreateLeadScreen());
              case 3:
                _openPage(const PromotAdmin());
              case 4:
                _openPage(const HistoryAdmin());
            }
          },
          items: const [
            NavItem(Icons.home_outlined, Icons.home, 'Home'),
            NavItem(Icons.person_add_outlined, Icons.person_add, 'Add tutor'),
            NavItem(Icons.add_circle_outline, Icons.add_circle, 'Add lead'),
            NavItem(Icons.campaign_outlined, Icons.campaign, 'Promote'),
            NavItem(Icons.bar_chart, Icons.bar_chart, 'Reports'),
          ],
        ),
      );
    });
  }

  Widget _leadList(bool Function(StudentLead) test, Widget empty) {
    return RefreshIndicator(
      onRefresh: _refreshLeads,
      child: Obx(() {
        final all = leadController.studentLeads;
        if (leadController.isLoading.value && all.isEmpty) {
          return const LoadingList();
        }
        final leads = all.where(test).toList();
        if (leads.isEmpty) return empty;
        return ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: leads.length,
          separatorBuilder: (_, __) => const Divider(),
          itemBuilder: (_, i) {
            final l = leads[i];
            return LeadRow(
              id: l.id,
              course: l.courseName,
              subject: l.subjectName,
              board: l.boardName,
              price: l.price,
              name: l.studentName,
              location: l.location,
              state: l.state,
              mode: l.mode,
              maxTutors: int.tryParse(l.leadCount),
              date: l.createdAt,
              status: _isGrabbed(l)
                  ? 'Grabbed'
                  : _isDeclined(l)
                      ? 'Declined'
                      : null,
              statusTone: _isDeclined(l) ? Tone.danger : Tone.success,
              onTap: () => _openDetails(l),
            );
          },
        );
      }),
    );
  }

  /// Opens a bottom-bar page, then reloads leads
  /// (a lead may have been created or edited there).
  Future<void> _openPage(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (!mounted) return;
    await _refreshLeads();
  }

  Future<void> _openDetails(StudentLead lead) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => details.LeadDetailsScreen(enquiry: lead),
      ),
    );
    if (!mounted) return;
    await _refreshLeads();
  }
}
