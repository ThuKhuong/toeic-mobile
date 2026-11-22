import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import '../controllers/home_controller.dart';
import '../ui/toeic_theme.dart';
import '../ui/toeic_widgets.dart';
import 'test_history_screen.dart';
import 'attempt_results_screen.dart';

import '../core/api_client.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final c = Get.isRegistered<HomeController>()
        ? Get.find<HomeController>()
        : Get.put(HomeController());
    final user = Get.find<AuthController>();
    return StudyScaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const StudyBrand(),
        actions: [
          IconButton(
            tooltip: 'Lịch sử làm bài',
            onPressed: () => Get.to(() => const TestHistoryScreen()),
            icon: const Icon(Icons.history_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      bottomNavigationBar: const StudyNavigation(selected: 0),
      body: RefreshIndicator(
        onRefresh: c.refreshDashboard,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: StudyPage(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Obx(
                  () => Text(
                    'Xin chào, ${user.user?['full_name'] ?? 'bạn'}',
                    style: const TextStyle(color: ToeicColors.muted),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Luyện thi TOEIC',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () => Get.toNamed('/test'),
                  icon: const Icon(Icons.article_outlined, size: 20),
                  label: const Text('Bắt đầu luyện đề'),
                ),
                const SizedBox(height: 22),
                Obx(() {
                  if (c.error.isNotEmpty) {
                    return Text(
                      c.error.value,
                      style: const TextStyle(color: ToeicColors.error),
                    );
                  }
                  return Row(
                    children: [
                      Expanded(
                        child: StudyMetric(
                          value: c.loading.value
                              ? '—'
                              : '${c.completed.length}',
                          label: 'Bài đã hoàn thành',
                          icon: Icons.task_alt,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StudyMetric(
                          value: c.loading.value ? '—' : '${c.minutes}',
                          label: 'Phút luyện tập',
                          icon: Icons.schedule,
                        ),
                      ),
                    ],
                  );
                }),
                const SizedBox(height: 30),
                _section(context, 'Luyện theo kỹ năng', '7 phần thi'),
                const SizedBox(height: 14),
                StudyAdaptiveGrid(
                  children: [
                    _skill(
                      context,
                      title: 'Listening',
                      subtitle: 'Nghe hiểu trong ngữ cảnh',
                      icon: Icons.headphones_rounded,
                      color: ToeicColors.teal,
                      background: ToeicColors.mint,
                      parts: const [1, 2, 3, 4],
                    ),
                    _skill(
                      context,
                      title: 'Reading',
                      subtitle: 'Đọc hiểu & ngữ pháp',
                      icon: Icons.auto_stories_outlined,
                      color: ToeicColors.blue,
                      background: ToeicColors.ice,
                      parts: const [5, 6, 7],
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => Get.toNamed('/vocab-quiz'),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: ToeicColors.peach,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(
                              Icons.style_outlined,
                              color: ToeicColors.coral,
                            ),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Một chút từ vựng mỗi ngày',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Ôn nhanh qua câu hỏi theo chủ đề',
                                  style: TextStyle(
                                    color: ToeicColors.muted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right,
                            color: ToeicColors.muted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 26),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Lần luyện gần đây',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    TextButton(
                      onPressed: () => Get.to(() => const TestHistoryScreen()),
                      child: const Text('Tất cả'),
                    ),
                  ],
                ),
                Obx(() {
                  if (c.loading.value) {
                    return const Padding(
                      padding: EdgeInsets.all(20),
                      child: LinearProgressIndicator(),
                    );
                  }
                  final recent = c.completed.take(3).toList();
                  if (recent.isEmpty) {
                    return const Card(
                      child: StudyEmpty(
                        title: 'Bắt đầu từ bài đầu tiên',
                        message:
                            'Kết quả luyện thi của bạn sẽ xuất hiện ở đây.',
                        icon: Icons.insights_outlined,
                      ),
                    );
                  }
                  return Column(
                    children: recent
                        .map(
                          (a) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Card(
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 6,
                                ),
                                title: Text(
                                  a['test_name']?.toString() ??
                                      'Bài luyện TOEIC',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  '${studyDate(a['end_time'])} · ${a['total_correct']}/${a['total_questions']} câu đúng',
                                ),
                                trailing: StudyTag(
                                  a['toeic_estimated_total'] != null
                                      ? "Ước tính ${a['toeic_estimated_total']}/990"
                                      : '${studyInt(a['score'])}%',
                                ),
                                onTap: () async {
                                  try {
                                    final result = await ApiClient().get(
                                      '/tests/attempts/${a['attempt_id']}/results',
                                    );
                                    Get.to(
                                      () => AttemptResultsScreen(
                                        result: Map<String, dynamic>.from(
                                          result,
                                        ),
                                      ),
                                    );
                                  } catch (_) {
                                    c.error.value =
                                        'Chưa tải được kết quả. Hãy thử lại trong Lịch sử.';
                                  }
                                },
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  );
                }),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _section(BuildContext context, String title, String label) => Row(
    children: [
      Expanded(
        child: Text(title, style: Theme.of(context).textTheme.titleLarge),
      ),
      Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          letterSpacing: 0,
          color: ToeicColors.muted,
          fontWeight: FontWeight.w400,
        ),
      ),
    ],
  );
  Widget _skill(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required Color background,
    required List<int> parts,
  }) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: ToeicColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: parts
                .map(
                  (part) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          minimumSize: const Size(0, 44),
                        ),
                        onPressed: () =>
                            Get.toNamed('/test', arguments: {'part': part}),
                        child: Text(
                          'Part $part',
                          style: TextStyle(fontSize: 12, color: color),
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    ),
  );
}
