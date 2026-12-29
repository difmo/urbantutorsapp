import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';

import 'package:urbantutorsapp/controllers/coins_controller.dart';
import 'package:urbantutorsapp/controllers/profile_update_controller.dart';
import 'package:urbantutorsapp/controllers/tutor_leads_controller.dart';
import 'package:urbantutorsapp/models/grabbed_lead_model.dart';
import 'package:urbantutorsapp/models/tutor_lead.dart';

import 'package:urbantutorsapp/screens/tutor/enquiry_details_page_tutor.dart';
import 'package:urbantutorsapp/screens/tutor/grabbed_lead_details_page.dart';

import 'package:urbantutorsapp/widgets/ui/ui.dart';

class DashboardHomeTab extends StatefulWidget {
  const DashboardHomeTab({super.key});
  @override
  State<DashboardHomeTab> createState() => _DashboardHomeTabState();
}

class _DashboardHomeTabState extends State<DashboardHomeTab>
    with SingleTickerProviderStateMixin {
  // Separate ranges for each tab
  RangeValues _nearbyRange = const RangeValues(1, 15);
  RangeValues _allRange = const RangeValues(1, 50);

  late final TabController _tab;

  final TutorLeadsController _leads = Get.put(TutorLeadsController());
  late final CoinsController _coins;
  late final ProfileUpdateController _p;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this, initialIndex: 1);

    _coins = Get.isRegistered<CoinsController>()
        ? Get.find<CoinsController>()
        : Get.put(CoinsController());
    _coins.refreshAll();

    _p = Get.isRegistered<ProfileUpdateController>()
        ? Get.find<ProfileUpdateController>()
        : Get.put(ProfileUpdateController());
    // Tutor location is needed for distance filtering.
    if (_p.tutorprofileData.value == null) _p.fetchProfileForTutor();
  }

  bool _isGrabbed(TutorLead e) => _leads.grabbedFor(e.id) != null;

  /// Distance in km from the tutor's saved location to the lead, or null
  /// when either side has no coordinates.
  double? _distanceKm(TutorLead e) {
    final t = _p.tutorprofileData.value;
    final lat = double.tryParse(e.latitude.trim());
    final lng = double.tryParse(e.longitude.trim());
    if (t?.latitude == null ||
        t?.longitude == null ||
        lat == null ||
        lng == null) {
      return null;
    }
    return Geolocator.distanceBetween(t!.latitude!, t.longitude!, lat, lng) /
        1000;
  }

  bool _isOffline(TutorLead e) => e.mode.trim().toLowerCase() == 'offline';

  /// Offline leads must lie within [range]; online leads are location-free.
  /// Leads without coordinates are kept (distance unknown).
  bool _inRange(TutorLead e, RangeValues range) {
    if (!_isOffline(e)) return true;
    final d = _distanceKm(e);
    return d == null || (d >= range.start - 1 && d <= range.end);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TabBar(
          controller: _tab,
          labelPadding: const EdgeInsets.symmetric(horizontal: 4),
          tabs: const [
            Tab(text: 'Nearby'),
            Tab(text: 'All enquiries'),
            Tab(text: 'Connected'),
          ],
        ),
        Expanded(
          child: Obx(() {
            // Read here so every tab rebuilds with them.
            final loading = _leads.isLoading.value;
            final error = _leads.error.value;
            _leads.grabbedLeads.length;
            _p.tutorprofileData.value;
            final all = _leads.leads.toList();
            return PageWidth(
              child: TabBarView(
                controller: _tab,
                children: [
                  _leadList(
                    all.where(
                        (e) => _isOffline(e) && _inRange(e, _nearbyRange)),
                    loading: loading && all.isEmpty,
                    error: all.isEmpty ? error : '',
                    onRefresh: _leads.refreshAll,
                    range: _DistanceFilter(
                      range: _nearbyRange,
                      max: 15,
                      onChanged: (v) => setState(() => _nearbyRange = v),
                    ),
                    empty: const MessageView(
                      icon: Icons.location_searching,
                      title: 'No home tuition in this range',
                      message: 'Try a wider distance, or pull down to refresh.',
                    ),
                  ),
                  _leadList(
                    all.where((e) => _inRange(e, _allRange)),
                    loading: loading && all.isEmpty,
                    error: all.isEmpty ? error : '',
                    onRefresh: _leads.refreshAll,
                    range: _DistanceFilter(
                      range: _allRange,
                      max: 50,
                      onChanged: (v) => setState(() => _allRange = v),
                    ),
                    empty: const MessageView(
                      icon: Icons.inbox_outlined,
                      title: 'No enquiries right now',
                      message: 'New ones appear here. Pull down to refresh.',
                    ),
                  ),
                  _connectedList(loading, error),
                ],
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _leadList(
    Iterable<TutorLead> leads, {
    required bool loading,
    required String error,
    required Future<void> Function() onRefresh,
    required Widget range,
    required Widget empty,
  }) {
    if (loading) return const LoadingList();
    if (error.isNotEmpty) {
      return MessageView.error(message: error, onRetry: onRefresh);
    }
    final items = leads.toList();
    return Column(
      children: [
        range,
        const Divider(),
        Expanded(
          child: RefreshIndicator(
            onRefresh: onRefresh,
            child: items.isEmpty
                ? empty
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const Divider(),
                    itemBuilder: (_, i) {
                      final e = items[i];
                      return LeadRow(
                        id: e.id,
                        course: e.courseName,
                        subject: e.subjectName,
                        board: e.boardName,
                        price: e.price,
                        name: e.studentName,
                        location: e.location,
                        state: e.state,
                        mode: e.mode,
                        maxTutors: _maxTutors(e),
                        distanceKm: _distanceKm(e),
                        date: e.createdAt,
                        status: _isGrabbed(e) ? 'Connected' : null,
                        onTap: () => _openDetails(e),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }

  static int _maxTutors(TutorLead lead) {
    final n = int.tryParse(lead.leadCount.trim()) ?? 0;
    return n > 0 ? n : 1;
  }

  /// Leads this tutor has already paid for.
  Widget _connectedList(bool loading, String error) {
    final items = _leads.grabbedLeads;
    if (items.isEmpty && loading) return const LoadingList();
    if (items.isEmpty && error.isNotEmpty) {
      return MessageView.error(message: error, onRetry: _leads.loadGrabbed);
    }
    return RefreshIndicator(
      onRefresh: _leads.loadGrabbed,
      child: items.isEmpty
          ? const MessageView(
              icon: Icons.handshake_outlined,
              title: 'No connections yet',
              message:
                  'Enquiries you connect with are kept here with their phone number.',
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(),
              itemBuilder: (_, i) {
                final e = items[i];
                return LeadRow(
                  id: e.leadId,
                  course: e.courseName,
                  subject: e.subjectName,
                  board: e.boardName,
                  price: e.price,
                  name: e.studentName,
                  location: e.location,
                  state: e.state,
                  mode: e.mode,
                  status: 'Connected',
                  onTap: () => _openGrabDetails(e),
                );
              },
            ),
    );
  }

  void _openDetails(TutorLead e) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LeadDetailPage(
          enquiry: e,
        ),
      ),
    );
  }

  void _openGrabDetails(GrabLead e) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GrabbedLeadDetailsPage(enquiry: e),
      ),
    );
  }
}

/// Distance slider above a list of enquiries.
class _DistanceFilter extends StatelessWidget {
  const _DistanceFilter(
      {required this.range, required this.max, required this.onChanged});

  final RangeValues range;
  final double max;
  final ValueChanged<RangeValues> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final from = '${range.start.round()} km', to = '${range.end.round()} km';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 4),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Distance', style: text.bodySmall!.copyWith(fontSize: 12)),
              Text('${range.start.round()}–$to', style: text.titleSmall),
            ],
          ),
          Expanded(
            child: RangeSlider(
              values: range,
              min: 1,
              max: max,
              divisions: max.toInt() - 1,
              labels: RangeLabels(from, to),
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}
