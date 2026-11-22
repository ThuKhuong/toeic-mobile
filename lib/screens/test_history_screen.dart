import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../core/api_client.dart';
import '../controllers/auth_controller.dart';
import '../ui/toeic_widgets.dart';
import '../ui/toeic_theme.dart';
import 'attempt_results_screen.dart';
import 'test_screen.dart';

class TestHistoryScreen extends StatefulWidget {
  const TestHistoryScreen({super.key});
  @override
  State<TestHistoryScreen> createState() => _TestHistoryScreenState();
}

class _TestHistoryScreenState extends State<TestHistoryScreen> {
  final api = ApiClient();
  List<Map<String, dynamic>> attempts = [];
  bool loading = true;
  String? error;
  String filter = 'all';
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final id = Get.find<AuthController>().user?['user_id'];
      final response = await api.get('/tests/attempts/user/$id');
      if (!mounted) return;
      attempts =
          (response as List).map((a) => Map<String, dynamic>.from(a)).toList()
            ..sort(
              (a, b) => '${b['start_time']}'.compareTo('${a['start_time']}'),
            );
    } catch (_) {
      error = 'Không tải được lịch sử. Vui lòng thử lại.';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> view(Map<String, dynamic> attempt) async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await api.get(
        '/tests/attempts/${attempt['attempt_id']}/results',
      );
      if (mounted) {
        Get.to(
          () => AttemptResultsScreen(result: Map<String, dynamic>.from(result)),
        );
      }
    } catch (_) {
      error = 'Không tải được kết quả bài thi.';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Lịch sử luyện đề')),
    body: RefreshIndicator(
      onRefresh: load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: StudyPage(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const StudyHeading(
                title: 'Bài làm của bạn',
                subtitle: 'Tiếp tục bài đang làm hoặc xem kết quả bài đã nộp.',
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 8,
                children: [
                  for (final item in const [
                    ('all', 'Tất cả'),
                    ('done', 'Đã hoàn thành'),
                    ('pending', 'Đang làm'),
                  ])
                    ChoiceChip(
                      label: Text(item.$2),
                      selected: filter == item.$1,
                      onSelected: (_) => setState(() => filter = item.$1),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              if (loading)
                const Center(child: CircularProgressIndicator())
              else if (error != null)
                StudyEmpty(
                  title: 'Chưa tải được dữ liệu',
                  message: error!,
                  onRetry: load,
                )
              else if (filtered.isEmpty)
                const StudyEmpty(
                  title: 'Chưa có bài luyện',
                  message:
                      'Kết quả của bạn sẽ xuất hiện tại đây sau khi luyện đề.',
                )
              else
                ...filtered.map((a) {
                  final done = a['is_completed'] == true;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: done
                            ? () => view(a)
                            : () async {
                                await Get.to(
                                  () => TestScreen(
                                    attemptId: studyInt(a['attempt_id']),
                                  ),
                                );
                                if (mounted) await load();
                              },
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              StudyTag(
                                done ? 'Đã hoàn thành' : 'Đang làm',
                                color: done
                                    ? ToeicColors.teal
                                    : ToeicColors.coral,
                                background: done
                                    ? ToeicColors.mint
                                    : ToeicColors.peach,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                '${a['test_name'] ?? 'Bài luyện TOEIC'}',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                studyDate(a['start_time']),
                                style: const TextStyle(
                                  color: ToeicColors.muted,
                                ),
                              ),
                              if (done &&
                                  a['toeic_estimated_total'] != null) ...[
                                const SizedBox(height: 12),
                                StudyTag(
                                  'TOEIC ước tính: ${a['toeic_estimated_total']}/990',
                                ),
                              ],
                              if (done) ...[
                                const Divider(height: 28),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${studyInt(a['total_correct'])}/${studyInt(a['total_questions'])} câu đúng · ${studyInt(a['time_spent'])} phút',
                                      ),
                                    ),
                                    const Icon(
                                      Icons.arrow_forward,
                                      size: 20,
                                      color: ToeicColors.teal,
                                    ),
                                  ],
                                ),
                              ],
                              if (!done) ...[
                                const SizedBox(height: 12),
                                Text(
                                  'Đã trả lời ${studyInt(a['answered_count'])}/${studyInt(a['total_questions'])} câu',
                                ),
                                TextButton.icon(
                                  onPressed: () async {
                                    await Get.to(
                                      () => TestScreen(
                                        attemptId: studyInt(a['attempt_id']),
                                      ),
                                    );
                                    if (mounted) await load();
                                  },
                                  icon: const Icon(Icons.play_arrow),
                                  label: const Text('Tiếp tục làm'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    ),
  );
  List<Map<String, dynamic>> get filtered => attempts
      .where(
        (a) =>
            filter == 'all' ||
            (filter == 'done'
                ? a['is_completed'] == true
                : a['is_completed'] != true),
      )
      .toList();
}
