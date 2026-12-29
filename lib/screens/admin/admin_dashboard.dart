
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';

import 'package:urbantutorsapp/controllers/coins_controller.dart';
import 'package:urbantutorsapp/controllers/lead_controller.dart';
import 'package:urbantutorsapp/controllers/profile_update_controller.dart';

import 'package:urbantutorsapp/models/lead__model.dart';

import 'package:urbantutorsapp/screens/admin/create_lead_screen.dart' as create;
import 'package:urbantutorsapp/screens/admin/lead_details_screen.dart' as details;
import 'package:urbantutorsapp/screens/admin/add_tutor_admin.dart';
import 'package:urbantutorsapp/screens/admin/history_admin.dart';
import 'package:urbantutorsapp/screens/admin/promot_admin.dart';

import 'package:urbantutorsapp/screens/tutor/tutor_coins_screen.dart';
import 'package:urbantutorsapp/widgets/admin_drawer.dart';
import '../../theme/theme_constants.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final TabController _tabController;

  // Tab labels
  final List<String> _tabs = const [
    'All Posted Leads',
    'Grabbed Leads',
    'Declined Leads',
  ];

  final LeadController leadController = Get.put(LeadController());

  late final CoinsController _coins;
  late final ProfileUpdateController _p;

  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    leadController.fetchLeads();

    _tabController = TabController(length: _tabs.length, vsync: this)
      ..addListener(() => setState(() {}));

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

  num _toNum(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v;
    return num.tryParse(v.toString()) ?? 0;
  }

  String _initial(String? name) {
    final n = (name ?? '').trim();
    if (n.isEmpty) return 'B';
    return n.characters.first.toUpperCase();
  }

  String _firstName(String? name) {
    final n = (name ?? '').trim();
    if (n.isEmpty) return 'Bureau';
    final parts = n.split(RegExp(r'\s+'));
    return parts.first;
  }

  String _greet() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good Morning';
    if (h < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  @override
  Widget build(BuildContext context) {
    final primary = AppColors.primaryColor;
    final accent = AppColors.accentColor;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      key: _scaffoldKey,
      extendBodyBehindAppBar: false,
      endDrawer: Admindrawer(),
      appBar: AppBar(
        elevation: 0, // cleaner edge; we'll draw our own line
        backgroundColor: primary,
        toolbarHeight: 80,
        titleSpacing: 0,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [primary, accent],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        title: Obx(() {
          final loading =
              _coins.loadingCoins.value || _coins.loadingMyCoins.value;
          final wallet = _coins.myCoins.value;
          final balanceStr = _toNum(wallet?.available).toStringAsFixed(0);
          final prof = _p.adminProfileData.value;
          final name = prof?.tutorburoName?.trim();
             final profilePicture= prof?.profilePicture?.trim();
          final initial = _initial(name);
          final displayName = _firstName(name);
          final greet = _greet();

          if (loading && wallet == null) {
            return const SizedBox(
              height: 24,
              child: Align(
                alignment: Alignment.centerLeft,
                child: CircularProgressIndicator(color: Colors.white),
              ),
            );
          }

          return Row(
            children: [
              const SizedBox(width: 8),
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(width: 2, color: AppColors.primaryColor),
                  gradient: LinearGradient(
                    colors: [primary, accent],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                padding: const EdgeInsets.all(2),
                child: profilePicture != null && profilePicture.isNotEmpty
                    ? ClipOval(
                        child: FadeInImage.assetNetwork(
                          placeholder: 'assets/icons/logogog.jpeg',
                          image: 'https://urbantutors.pro/$profilePicture',
                          fit: BoxFit.cover,
                          width: 40,
                          height: 40,
                        ),
                      )
                    : CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.blue,
                        child: Text(
                          initial,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$greet,',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () {
                  _openPage(const TutorCoinsScreen());
                },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(width: 2, color: AppColors.primaryColor),
                  ),
                  child: Text(
                    "Coins: $balanceStr",
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
            ],
          );
        }),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(44),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Divider(
                height: 1,
                thickness: 1,
                color: Colors.white.withValues(alpha: 0.25),
              ),
              TabBar(
                tabAlignment: TabAlignment.center,
                controller: _tabController,
                isScrollable: true,
                labelPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                padding: EdgeInsets.zero,
                indicatorPadding: EdgeInsets.zero,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white70,
                indicatorColor: Colors.white,
                indicatorWeight: 3,
                indicatorSize: TabBarIndicatorSize.label,
                overlayColor: WidgetStateProperty.all(Colors.transparent),
                splashFactory: NoSplash.splashFactory,
                labelStyle: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
                tabs: _tabs
                    .map(
                      (t) => Tab(
                        child: Text(t, maxLines: 1, overflow: TextOverflow.fade),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
        actions: [
          Builder(
            builder: (ctx) => IconButton(
              icon: const Icon(Icons.menu, color: Colors.white, size: 45),
              onPressed: () => Scaffold.maybeOf(ctx)?.openEndDrawer(),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),

      body: TabBarView(
        controller: _tabController,
        physics: const BouncingScrollPhysics(),
        children: _tabs.asMap().entries.map((entry) {
          final tabIndex = entry.key;
          final tabLabel = entry.value;

          return RefreshIndicator(
            onRefresh: _refreshLeads,
            child: Obx(() {
              if (leadController.isLoading.value) {
                return const Center(child: CircularProgressIndicator());
              }
              final all = leadController.studentLeads;

              // Filter
              late final List<StudentLead> filtered;
              if (tabIndex == 1) {
                filtered = all.where((l) {
                  final s = l.status.toString().toLowerCase();
                  return s.contains('grab') || s == '2' || s == 'grabbed';
                }).toList();
              } else if (tabIndex == 2) {
                filtered = all.where((l) {
                  final s = l.status.toString().toLowerCase();
                  return s.contains('declin') || s == '3';
                }).toList();
              } else {
                filtered = all;
              }

              if (filtered.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Lottie.asset(
                        'assets/icons/animation/empty.json',
                        width: 200,
                        repeat: true,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        tabIndex == 0
                            ? 'No Leads Created'
                            : 'No Leads ${tabLabel.replaceAll("Leads", "").trim()} Yet',
                        style: const TextStyle(
                          fontSize: 15,
                          color: Colors.black54,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        "[ Caution : Only Put Genuine Leads ]",
                        style: TextStyle(
                          fontSize: 16,
                          color: AppColors.primaryColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics()),
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 28),
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final lead = filtered[index];
                  return _LeadCard(
                    lead: lead,
                    onReadMore: () => _openDetails(lead),
                  );
                },
              );
            }),
          );
        }).toList(),
      ),

      // bottom nav (trimmed paddings)
      bottomNavigationBar: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BottomAppBar(
          shape: const CircularNotchedRectangle(),
          color: Colors.white.withValues(alpha: .94),
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                Expanded(
                  child: _NavItem(
                    icon: FontAwesomeIcons.house.data,
                    label: 'Home',
                    selected: _selectedIndex == 0,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedIndex = 0);
                    },
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedIndex = 1);
                      _openPage(AddTutorAdmin());
                    },
                    child: FittedBox(fit: BoxFit.scaleDown, child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Image(
                          image: AssetImage('assets/icons/profile.jpg'),
                          height: 32,
                          width: 32,
                        ),
                        SizedBox(height: 2),
                        Text("Tutor", style: TextStyle(fontSize: 11)),
                      ],
                    ),),
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    icon: FontAwesomeIcons.plus.data,
                    label: 'Add Lead',
                    selected: _selectedIndex == 2,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedIndex = 2);
                      _openPage(const create.CreateLeadScreen());
                    },
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    icon: FontAwesomeIcons.share.data,
                    label: 'Promote',
                    selected: _selectedIndex == 3,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedIndex = 3);
                      _openPage(PromotAdmin());
                    },
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    icon: Icons.history,
                    label: 'Report',
                    selected: _selectedIndex == 4,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedIndex = 4);
                      _openPage(HistoryAdmin());
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Opens a bottom-bar page, then returns the bar to Home and reloads leads
  /// (a lead may have been created or edited there).
  Future<void> _openPage(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (!mounted) return;
    setState(() => _selectedIndex = 0);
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

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final active = Colors.lightGreen;
    final inactive = const Color(0xFF9AA1A6);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 36),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 24, color: selected ? active : inactive),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? Colors.black87 : inactive,
                  ),
                ),
                if (selected)
                  Container(
                    margin: const EdgeInsets.only(top: 2),
                    width: 6,
                    height: 6,
                    decoration:
                        BoxDecoration(color: active, shape: BoxShape.circle),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LeadCard extends StatelessWidget {
  const _LeadCard({
    required this.lead,
    required this.onReadMore,
  });

  final StudentLead lead;
  final VoidCallback onReadMore;

  @override
  Widget build(BuildContext context) {
    final hasBoard = lead.boardName.trim().isNotEmpty &&
        lead.boardName.trim().toLowerCase() != 'null' &&
        lead.boardName.trim() != '—';
    final hasMaxTutors = (int.tryParse(lead.leadCount) ?? 0) > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.primaryColor.withValues(alpha: 0.18),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
          BoxShadow(
            color: AppColors.primaryColor.withValues(alpha: 0.04),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onReadMore,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header: Lead No + Date
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primaryColor.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Lead No: ',
                            style: TextStyle(
                              color: AppColors.primaryColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            '#${lead.id}',
                            style: const TextStyle(
                              color: Color(0xFFE53935),
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (lead.createdAt != null)
                      Flexible(child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.calendar_today_outlined,
                              size: 13, color: Colors.grey.shade500),
                          const SizedBox(width: 4),
                          Flexible(child: Text(
                                _fmtDate(lead.createdAt!),
                      overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),),
                        ],
                      ),),
                  ],
                ),
                const SizedBox(height: 10),
                Divider(height: 1, thickness: 1, color: Colors.grey.shade100),
                const SizedBox(height: 10),

                // Lead info rows
                _infoRow(
                  icon: Icons.person_outline_rounded,
                  label: 'Name',
                  value: lead.studentName.trim().isEmpty
                      ? '—'
                      : lead.studentName.trim(),
                ),
                if (hasBoard) ...[
                  const SizedBox(height: 7),
                  _infoRow(
                    icon: Icons.account_balance_outlined,
                    label: 'Board',
                    value: lead.boardName.trim(),
                  ),
                ],
                const SizedBox(height: 7),
                _infoRow(
                  icon: Icons.school_outlined,
                  label: 'Class',
                  value: lead.courseName.trim().isEmpty
                      ? '—'
                      : lead.courseName.trim(),
                ),
                const SizedBox(height: 7),
                _infoRow(
                  icon: Icons.menu_book_rounded,
                  label: 'Subject',
                  value: lead.subjectName.trim().isEmpty
                      ? '—'
                      : lead.subjectName.trim(),
                ),
                const SizedBox(height: 7),
                _infoRow(
                  icon: Icons.location_on_outlined,
                  label: 'Location',
                  value: _cleanLocation(lead.location, lead.state),
                ),
                const SizedBox(height: 7),

                // Mode + Max Tutors Pill
                Row(
                  children: [
                    _iconBox(Icons.videocam_outlined),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            const TextSpan(
                              text: 'Mode: ',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.textColor,
                                fontSize: 13.5,
                              ),
                            ),
                            TextSpan(
                              text: lead.mode.trim().isEmpty
                                  ? '—'
                                  : lead.mode.trim(),
                              style: const TextStyle(
                                fontWeight: FontWeight.w500,
                                color: AppColors.textColor,
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (hasMaxTutors) leadCountPill('Max ${lead.leadCount}'),
                  ],
                ),
                const SizedBox(height: 7),

                // Fee + Read more
                Row(
                  children: [
                    _iconBox(Icons.currency_rupee_rounded),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text(
                            'Fee: ',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textColor,
                              fontSize: 13.5,
                            ),
                          ),
                          Text(
                            "₹${lead.price}/Hr",
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryColor,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: onReadMore,
                            child: const Text(
                              '(Read more)',
                              style: TextStyle(
                                color: Color(0xFF1976D2),
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Widget _iconBox(IconData icon) {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: AppColors.accentColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: AppColors.accentColor, size: 16),
    );
  }

  static Widget _infoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _iconBox(icon),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$label: ',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textColor,
                      fontSize: 13.5,
                    ),
                  ),
                  TextSpan(
                    text: value,
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      color: AppColors.textColor,
                      fontSize: 13.5,
                    ),
                  ),
                ],
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );
  }

  static String _cleanLocation(String location, [String? state]) {
    final parts = <String>[];
    if (location.trim().isNotEmpty) {
      for (final seg in location.split(',')) {
        final s = seg.trim();
        if (s.isNotEmpty && !parts.any((p) => p.toLowerCase() == s.toLowerCase())) {
          parts.add(s);
        }
      }
    }
    if (state != null && state.trim().isNotEmpty) {
      for (final seg in state.split(',')) {
        final s = seg.trim();
        if (s.isNotEmpty && !parts.any((p) => p.toLowerCase() == s.toLowerCase())) {
          parts.add(s);
        }
      }
    }
    final result = parts.join(', ').replaceAll(RegExp(r'[\s,]+$'), '').trim();
    return result.isEmpty ? '—' : result;
  }

  static String _fmtDate(DateTime d) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }
}

Widget leadCountPill(String text) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: const Color(0xFF0088FF),
      borderRadius: BorderRadius.circular(12),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF0088FF).withValues(alpha: 0.28),
          blurRadius: 4,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w700,
        fontSize: 11.5,
        letterSpacing: 0.2,
      ),
    ),
  );
}
