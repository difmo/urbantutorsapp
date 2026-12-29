import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:urbantutorsapp/controllers/profile_update_controller.dart';
import 'package:urbantutorsapp/controllers/tutor_pro_controller.dart';
import 'package:urbantutorsapp/models/nearby_student.dart';
import 'package:urbantutorsapp/screens/tutor/pro_offer.dart';
import 'package:urbantutorsapp/screens/tutor/pro_plan_picker.dart';
import 'package:urbantutorsapp/screens/tutor/tutor_coins_screen.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

class TutorChatScreen extends StatefulWidget {
  const TutorChatScreen({
    super.key,
    this.latitude, // optional override; otherwise device GPS / profile
    this.longitude,
    this.radiusKm = 10,
    this.subscriptionPlanId = 1, // default Pro plan
  });

  final double? latitude;
  final double? longitude;
  final int radiusKm;
  final int subscriptionPlanId;

  @override
  State<TutorChatScreen> createState() => _TutorChatScreenState();
}

class _TutorChatScreenState extends State<TutorChatScreen> {
  late final TutorProController _c;

  @override
  void initState() {
    super.initState();
    _c = Get.isRegistered<TutorProController>()
        ? Get.find<TutorProController>()
        : Get.put(TutorProController());

    // Defer network + Rx updates to next frame to avoid build conflicts
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  double? _lat;
  double? _lng;

  /// Where to search from: explicit override, then device GPS, then the
  /// location saved in the tutor's profile.
  Future<bool> _resolveLocation() async {
    if (widget.latitude != null && widget.longitude != null) {
      _lat = widget.latitude;
      _lng = widget.longitude;
      return true;
    }
    try {
      if (await Geolocator.isLocationServiceEnabled()) {
        var perm = await Geolocator.checkPermission();
        if (perm == LocationPermission.denied) {
          perm = await Geolocator.requestPermission();
        }
        if (perm == LocationPermission.whileInUse ||
            perm == LocationPermission.always) {
          final pos = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.medium,
              timeLimit: Duration(seconds: 10),
            ),
          );
          _lat = pos.latitude;
          _lng = pos.longitude;
          return true;
        }
      }
    } catch (e) {
      debugPrint('Nearby: GPS unavailable: $e');
    }
    final profile = Get.find<ProfileUpdateController>();
    if (profile.tutorprofileData.value == null) {
      await profile.fetchProfileForTutor();
    }
    final t = profile.tutorprofileData.value;
    if (t?.latitude != null && t?.longitude != null) {
      _lat = t!.latitude;
      _lng = t.longitude;
      return true;
    }
    return false;
  }

  Future<void> _load() async {
    if (_lat == null || _lng == null) {
      _c.isLoading.value = true;
      final ok = await _resolveLocation();
      if (!ok) {
        _c.isLoading.value = false;
        _c.error.value =
            'Turn on location access (or add your location to your profile) to see students near you.';
        return;
      }
    }
    await _c.load(latitude: _lat!, longitude: _lng!, radiusKm: widget.radiusKm);
  }

  Future<void> _buyPro() async {
    if (_lat == null || _lng == null) return _load();
    final planId = await pickProPlan(context);
    if (planId == null) return;
    await _c.buyProAndReload(
      subscriptionPlanId: planId,
      latitude: _lat!,
      longitude: _lng!,
      radiusKm: widget.radiusKm,
    );
  }

  bool get _isCoinError => _c.error.value.toLowerCase().contains('coin');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Obx(() {
        if (_c.isLoading.value && _c.students.isEmpty) {
          return const LoadingList(leading: true);
        }
        if (_c.error.isNotEmpty) {
          return _isCoinError
              ? MessageView(
                  icon: Icons.toll_outlined,
                  title: 'Not enough coins',
                  message: _c.error.value,
                  action: 'Add coins',
                  onAction: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const TutorCoinsScreen()),
                  ),
                )
              : MessageView.error(message: _c.error.value, onRetry: _load);
        }
        if (!_c.hasPro.value) {
          return ProOffer(busy: _c.isPurchasing.value, onBuy: _buyPro);
        }
        return PageWidth(
          child: RefreshIndicator(
            onRefresh: _load,
            child: _c.students.isEmpty
                ? MessageView(
                    icon: Icons.people_outline,
                    title: 'No students nearby',
                    message:
                        'Nobody within ${widget.radiusKm} km is looking right now.',
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: _c.students.length + 1,
                    separatorBuilder: (_, i) => i == 0
                        ? const SizedBox.shrink()
                        : const Divider(indent: 72),
                    itemBuilder: (_, i) => i == 0
                        ? SectionHeading(
                            'Students within ${widget.radiusKm} km',
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4))
                        : _StudentRow(student: _c.students[i - 1]),
                  ),
          ),
        );
      }),
    );
  }
}

class _StudentRow extends StatelessWidget {
  const _StudentRow({required this.student});
  final NearbyStudent student;

  /// False when the server hides the number, e.g. "xxxxxx1949".
  bool get _callable => RegExp(r'^\+?\d{10,13}$').hasMatch(student.mobile);

  Future<void> _call(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await launchUrl(Uri(scheme: 'tel', path: student.mobile));
    } catch (_) {}
    if (!opened) {
      messenger.showSnackBar(
          SnackBar(content: Text('Could not call ${student.mobile}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      minTileHeight: 76,
      leading: AppAvatar(name: student.name),
      title: Text(Fmt.title(student.name),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleSmall),
      subtitle: Text('${Fmt.join([
            student.subject.isEmpty ? 'Any subject' : student.subject,
            '${student.distanceKm.toStringAsFixed(1)} km away',
          ])}\n'
          '${student.mobile.isEmpty ? 'Number hidden' : student.mobile}'),
      trailing: _callable
          ? IconButton.outlined(
              tooltip: 'Call ${student.name}',
              icon: const Icon(Icons.call_outlined,
                  color: AppColors.primaryColor),
              onPressed: () => _call(context),
            )
          : null,
    );
  }
}
