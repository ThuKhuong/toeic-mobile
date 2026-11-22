import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/test_controller.dart';
import '../core/api_client.dart';
import 'package:intl/intl.dart';

class AiAssessmentPage extends StatefulWidget {
  final Future<Map<String, dynamic>> Function()? loadOverview;
  final ValueChanged<int>? onPractice;
  const AiAssessmentPage({super.key, this.loadOverview, this.onPractice});
  @override
  State<AiAssessmentPage> createState() => _AiAssessmentPageState();
}

class _AiAssessmentPageState extends State<AiAssessmentPage> {
  Map<String, dynamic>? _data;
  String? _error;
  bool _loading = false;
  ApiClient? _api;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final dynamic result = widget.loadOverview != null
          ? await widget.loadOverview!()
          : await (_api ??= ApiClient()).get('/ai/me/overview');
      if (result is! Map ||
          result['version'] != 'learning_overview_v1' ||
          result['totals'] is! Map ||
          result['parts'] is! List) {
        throw const FormatException('Invalid learning overview');
      }
      if (mounted) setState(() => _data = Map<String, dynamic>.from(result));
    } catch (error) {
      if (mounted) {
        setState(
          () => _error =
              error is ApiException && [401, 403].contains(error.statusCode)
              ? 'Phiên đăng nhập hết hạn. Hãy đăng nhập lại.'
              : 'Chưa tải được lịch sử luyện tập. Hãy kiểm tra kết nối và thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _practice(int part) {
    if (widget.onPractice != null) {
      widget.onPractice!(part);
      return;
    }
    if (Get.isRegistered<TestController>()) {
      final controller = Get.find<TestController>();
      if (controller.isTestActive) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Hãy hoàn tất bài đang làm trước khi chọn bài luyện mới.',
            ),
          ),
        );
        return;
      }
      controller.setFilter(part);
    }
    Get.toNamed('/test', arguments: {'part': part}, preventDuplicates: false);
  }

  String _percent(dynamic value) =>
      value is num ? '${(value * 100).toStringAsFixed(1)}%' : 'Chưa có';
  List<Map<String, dynamic>> _maps(dynamic value) => (value as List? ?? [])
      .whereType<Map>()
      .map((r) => Map<String, dynamic>.from(r))
      .toList();

  String _date(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    return date == null
        ? 'Chưa ghi nhận'
        : DateFormat('dd/MM/yyyy HH:mm').format(date.toLocal());
  }

  List<Map<String, dynamic>> _parts(dynamic value) {
    final available = _maps(value);
    return [
      for (var part = 1; part <= 7; part++)
        available.firstWhere(
          (item) => item['part'] == part,
          orElse: () => <String, dynamic>{
            'part': part,
            'total': 0,
            'answered': 0,
            'incorrect': 0,
            'unanswered': 0,
            'repeat_answers': 0,
          },
        ),
    ];
  }

  Widget _aiStatus(Map ai) {
    final recorded = ai['status'] == 'experimental_unvalidated';
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        recorded
            ? 'Ước lượng AI: thử nghiệm, chưa đủ kiểm định để kết luận năng lực. Dữ liệu đến ${_date(ai['as_of'])}.'
            : 'Ước lượng AI: chưa có kết quả đủ điều kiện sử dụng; thống kê lịch sử vẫn hiển thị.',
      ),
    );
  }

  Widget _partCard(Map<String, dynamic> part) {
    final first = part['first_answers'] as Map? ?? {};
    final trend = part['trend'] as Map? ?? {};
    final count = (first['answered'] as num? ?? 0).toInt();
    final history = _maps(part['history_points']);
    final hasHistory =
        (part['total'] as num? ?? 0) > 0 ||
        (part['answered'] as num? ?? 0) > 0 ||
        (part['unanswered'] as num? ?? 0) > 0;
    // Legacy 10+10 question groups may be in one attempt. A valid comparison
    // must identify two different completed attempts, with rates for each.
    final comparable =
        trend['status'] == 'descriptive_comparison' &&
        trend['previous_attempt_id'] != null &&
        trend['recent_attempt_id'] != null &&
        trend['previous_attempt_id'] != trend['recent_attempt_id'] &&
        trend['previous_rate'] is num &&
        trend['recent_rate'] is num;
    return Card(
      key: ValueKey('part-assessment-${part['part']}'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Part ${part['part']}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              !hasHistory
                  ? 'Chưa có dữ liệu'
                  : count < 10
                  ? 'Chưa đủ dữ liệu để nhận xét ổn định'
                  : 'Có thống kê lịch sử; chưa kết luận mạnh/yếu bằng AI',
            ),
            const SizedBox(height: 8),
            Text(
              count == 0
                  ? 'Chưa có câu trả lời lần đầu để nhận xét.'
                  : 'Lần trả lời đầu: đúng ${first['correct']}/$count câu · ${_percent(first['correct_rate'])}',
            ),
            if (count > 0) ...[
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: (first['correct_rate'] as num?)?.toDouble() ?? 0,
              ),
            ],
            const SizedBox(height: 8),
            Text(
              'Tổng lịch sử: ${part['answered']} lượt trả lời · ${part['incorrect']} lượt sai · ${part['unanswered']} câu bỏ trống',
            ),
            Text(
              'Có ${part['repeat_answers']} lượt làm lại; không tính là bằng chứng mới khi gợi ý ôn tập.',
            ),
            if (part['evidence_status'] == 'small_sample')
              const Text('Mẫu còn ít, cần thêm câu mới để có căn cứ so sánh.'),
            if (comparable) ...[
              const SizedBox(height: 8),
              Text(
                'Xu hướng kết quả câu mới giữa hai lượt: ${_percent(trend['previous_rate'])} → ${_percent(trend['recent_rate'])}.',
              ),
              Text(
                '${_date(trend['previous_at'])} → ${_date(trend['recent_at'])}',
              ),
              const Text(
                'Bộ câu có thể khác độ khó; thay đổi tỷ lệ đúng chưa chứng minh năng lực tăng hoặc giảm.',
              ),
              if (trend['small_sample'] == true)
                const Text(
                  'Số câu mới ở một trong hai lượt còn ít; cần thêm bài để nhận xét ổn định.',
                ),
            ] else ...[
              const SizedBox(height: 8),
              const Text(
                'Xu hướng: chưa đủ hai lượt làm khác nhau để đối chiếu.',
              ),
            ],
            _aiStatus(part['ai'] as Map? ?? {}),
            if (history.isNotEmpty)
              ExpansionTile(
                key: ValueKey('part-history-${part['part']}'),
                tilePadding: EdgeInsets.zero,
                title: Text('Lịch sử ${history.length} lượt làm'),
                children: [
                  for (final point in history)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Lượt ${point['attempt_id']} · ${_date(point['end_time'])}',
                      ),
                      subtitle: Text(
                        'Đúng ${point['correct']}/${point['answered']} câu đã trả lời · bỏ trống ${point['unanswered']} · ${point['repeat_answers']} câu làm lại',
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: part['practice_available'] == true
                  ? () => _practice((part['part'] as num).toInt())
                  : null,
              child: Text(
                part['practice_available'] == true
                    ? 'Luyện Part ${part['part']}'
                    : 'Chưa có bài luyện khả dụng',
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final totals = data?['totals'] as Map? ?? {};
    final recommendations = _maps(data?['recommendations']);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Đánh giá theo 7 Part'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
            tooltip: 'Cập nhật lịch sử',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Kết quả thực tế & hướng luyện tập',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Text(
              'Thống kê mô tả bài đã nộp; gợi ý dùng quy tắc từ lịch sử. Tín hiệu AI thử nghiệm được ghi riêng và chưa dùng để kết luận Part mạnh/yếu.',
            ),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: LinearProgressIndicator(),
              ),
            if (_error != null) ...[
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              TextButton(onPressed: _load, child: const Text('Thử lại')),
            ],
            if (data != null) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Thống kê lịch sử',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '${totals['attempts']} bài đã nộp · ${totals['answered']} lượt trả lời',
                      ),
                      Text(
                        'Đúng ${totals['correct']}/${totals['answered']} lượt · ${_percent(totals['correct_rate'])}',
                      ),
                      Text(
                        '${totals['unanswered']} câu bỏ trống được hiển thị riêng, không đưa vào tỷ lệ đúng ở trang này.',
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Câu trả lời lần đầu: ${totals['first_correct']}/${totals['first_answered']} đúng · ${_percent(totals['first_correct_rate'])}',
                      ),
                      Text(
                        '${totals['repeat_answers']} lượt làm lại được tách khỏi căn cứ gợi ý.',
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(data['summary']?.toString() ?? ''),
              ),
              if (recommendations.isNotEmpty) ...[
                Text(
                  'Gợi ý luyện tập theo quy tắc',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                for (final item in recommendations)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item['title'].toString(),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(item['reason'].toString()),
                          const SizedBox(height: 8),
                          FilledButton(
                            onPressed: () =>
                                _practice((item['part'] as num).toInt()),
                            child: const Text('Chọn bài luyện'),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 16),
              Text(
                'Bằng chứng từng Part',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const Text(
                'Ưu tiên ôn dựa trên tối đa 20 câu mới gần nhất của mỗi Part, với ít nhất 10 câu trả lời lần đầu. Đây là quy tắc gợi ý, chưa bảo đảm đánh giá năng lực.',
              ),
              for (final part in _parts(data['parts'])) _partCard(part),
              const SizedBox(height: 16),
              Text(data['limitation']?.toString() ?? ''),
            ],
          ],
        ),
      ),
    );
  }
}
