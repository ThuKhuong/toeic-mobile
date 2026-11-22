import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dio/dio.dart' as dio;
import 'package:get_storage/get_storage.dart';
import '../core/api_config.dart';
import '../controllers/profile_controller.dart';
import '../ui/toeic_widgets.dart';
import '../ui/toeic_theme.dart';
import 'test_history_screen.dart';
import '../ui/ai_assessment_page.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final c = Get.find<ProfileController>();
  bool uploading = false;
  String get base =>
      resolveApiBaseUrl(storedBaseUrl: GetStorage().read('api_base_url'));
  Future<void> upload() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1000,
      );
      if (file == null || !mounted) return;
      setState(() => uploading = true);
      final client = dio.Dio(
        dio.BaseOptions(
          baseUrl: base,
          headers: {
            'Authorization': 'Bearer ${GetStorage().read('auth_token')}',
          },
        ),
      );
      try {
        await client.post(
          '/users/me/avatar/upload',
          data: dio.FormData.fromMap({
            'avatar': dio.MultipartFile.fromBytes(
              await file.readAsBytes(),
              filename: file.name,
            ),
          }),
        );
      } finally {
        client.close();
      }
      await c.refreshProfile();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã cập nhật ảnh đại diện')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không tải được ảnh. Hãy thử lại.')),
        );
      }
    } finally {
      if (mounted) setState(() => uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) => StudyScaffold(
    appBar: AppBar(title: const Text('Hồ sơ học tập')),
    bottomNavigationBar: const StudyNavigation(selected: 3),
    body: Obx(() {
      if (c.isLoading) return const Center(child: CircularProgressIndicator());
      if (c.error.value.isNotEmpty) {
        return StudyEmpty(
          title: 'Chưa tải được hồ sơ',
          message: c.error.value,
          onRetry: c.refreshProfile,
        );
      }
      final user = c.userStats;
      final name = '${user['full_name'] ?? 'Học viên'}';
      final avatar = user['avatar_url']?.toString();
      final avatarUrl = avatar == null || avatar.isEmpty
          ? null
          : avatar.startsWith('http')
          ? avatar
          : '${base.replaceFirst(RegExp(r'/api/?$'), '')}/${avatar.replaceFirst(RegExp(r'^/'), '')}';
      return RefreshIndicator(
        onRefresh: c.refreshProfile,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: StudyPage(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 28),
                    child: Column(
                      children: [
                        SizedBox(
                          width: 112,
                          height: 112,
                          child: Stack(
                            children: [
                              Center(
                                child: CircleAvatar(
                                  radius: 48,
                                  backgroundColor: ToeicColors.mint,
                                  child: avatarUrl == null
                                      ? Text(
                                          name.isEmpty
                                              ? '?'
                                              : name.characters.first
                                                    .toUpperCase(),
                                          style: const TextStyle(
                                            fontSize: 32,
                                            color: ToeicColors.teal,
                                          ),
                                        )
                                      : ClipOval(
                                          child: Image.network(
                                            avatarUrl,
                                            width: 96,
                                            height: 96,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, _, _) =>
                                                const Icon(
                                                  Icons.person,
                                                  size: 48,
                                                ),
                                          ),
                                        ),
                                ),
                              ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: IconButton.filled(
                                  tooltip: uploading
                                      ? 'Đang tải ảnh'
                                      : 'Đổi ảnh đại diện',
                                  onPressed: uploading ? null : upload,
                                  style: IconButton.styleFrom(
                                    backgroundColor: ToeicColors.teal,
                                    foregroundColor: Colors.white,
                                    disabledBackgroundColor: ToeicColors.mint,
                                    side: const BorderSide(
                                      color: ToeicColors.background,
                                      width: 3,
                                    ),
                                    minimumSize: const Size(48, 48),
                                  ),
                                  icon: uploading
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.photo_camera_outlined,
                                          size: 22,
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          name,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user['email']?.toString() ?? '',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: ToeicColors.muted),
                        ),
                      ],
                    ),
                  ),
                ),
                Text(
                  'Thống kê luyện đề',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 14),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.insights),
                    title: const Text('Đánh giá theo 7 Part'),
                    subtitle: const Text(
                      'Xem bằng chứng từng Part và chọn phần cần ôn',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Get.to(() => const AiAssessmentPage()),
                  ),
                ),
                Card(
                  child: Column(
                    children: [
                      _stat(
                        Icons.task_alt,
                        'Bài đã hoàn thành',
                        '${user['tests_completed'] ?? 0}',
                      ),
                      _stat(
                        Icons.schedule,
                        'Thời gian luyện tập',
                        '${user['total_study_time'] ?? 0} phút',
                      ),
                      _stat(
                        Icons.track_changes,
                        'Tỷ lệ đúng / tổng câu',
                        '${user['accuracy_percentage'] ?? 0}%',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Tỷ lệ ở đây tính trên tổng câu, gồm câu bỏ trống. Mục hướng luyện tập tách riêng câu bỏ trống. Không phải điểm TOEIC quy đổi.',
                  style: TextStyle(color: ToeicColors.muted, fontSize: 12),
                ),
                const SizedBox(height: 24),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.history),
                    title: const Text('Lịch sử làm bài'),
                    subtitle: const Text('Xem kết quả và ôn lại câu sai'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Get.to(() => const TestHistoryScreen()),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Đăng xuất?'),
                          content: const Text(
                            'Bạn có thể đăng nhập lại để tiếp tục luyện tập.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Ở lại'),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('Đăng xuất'),
                            ),
                          ],
                        ),
                      );
                      if (confirmed == true) c.logout();
                    },
                    icon: const Icon(Icons.logout, size: 18),
                    label: const Text('Đăng xuất'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }),
  );
  Widget _stat(IconData icon, String label, String value) => ListTile(
    leading: Icon(icon, color: ToeicColors.teal),
    title: Text(label),
    trailing: Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
  );
}
