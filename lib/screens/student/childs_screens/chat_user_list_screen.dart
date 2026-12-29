import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/screens/controllers/masterdata_controller.dart';
import 'package:urbantutorsapp/screens/student/childs_screens/chat_screen.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

class ChatUserListScreen extends StatefulWidget {
  const ChatUserListScreen({super.key});

  @override
  State<ChatUserListScreen> createState() => _ChatUserListScreenState();
}

class _ChatUserListScreenState extends State<ChatUserListScreen> {
  final MasterDataController _master = Get.isRegistered<MasterDataController>()
      ? Get.find<MasterDataController>()
      : Get.put(MasterDataController());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        if (_master.masterData.value == null) {
          await _master.fetchMasterData();
        }
      } catch (e, st) {
        debugPrint('init hydrate error: $e\n$st');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return PageWidth(
      child: Obx(() {
        final teachers = _master.masterData.value?.data.teachers ?? [];
        if (_master.isLoading.value && teachers.isEmpty) {
          return const LoadingList(leading: true);
        }
        return RefreshIndicator(
          onRefresh: _master.fetchMasterData,
          child: teachers.isEmpty
              ? const MessageView(
                  icon: Icons.people_outline,
                  title: 'No tutors to show',
                  message: 'Pull down to refresh.',
                )
              : ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: teachers.length,
                  separatorBuilder: (_, __) => const Divider(indent: 72),
                  itemBuilder: (_, i) {
                    final t = teachers[i];
                    return ListTile(
                      minTileHeight: 68,
                      leading: AppAvatar(name: t.name),
                      title: Text(Fmt.title(t.name),
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: t.mobile.isEmpty ? null : Text(t.mobile),
                      trailing: const Icon(Icons.chevron_right,
                          color: AppColors.textFaint),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => ChatScreen(teacherName: t.name)),
                      ),
                    );
                  },
                ),
        );
      }),
    );
  }
}
