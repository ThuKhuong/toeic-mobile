import 'package:get/get.dart';
import '../core/api_client.dart';

class VocabQuizController extends GetxController {
  final ApiClient _api;
  VocabQuizController({ApiClient? apiClient}) : _api = apiClient ?? ApiClient();

  final _isLoading = false.obs;
  final submitting = false.obs;
  final error = ''.obs;
  final _questions = <Map<String, dynamic>>[].obs;
  final _index = 0.obs;
  final _selected = <int, String>{}.obs;
  final _topics = <Map<String, dynamic>>[].obs;
  final Rxn<int> _selectedTopicId = Rxn<int>();
  final _hasSelectedTopic = false.obs;
  Map<String, dynamic> _options = {};
  Map<String, dynamic>? _result;
  int? _sessionId;

  bool get isLoading => _isLoading.value;
  List<Map<String, dynamic>> get questions => _questions;
  int get currentIndex => _index.value;
  Map<int, String> get selected => _selected;
  List<Map<String, dynamic>> get topics => _topics;
  int? get selectedTopicId => _selectedTopicId.value;
  bool get hasSelectedTopic => _hasSelectedTopic.value;
  int get lastDurationMinutes => _result?['duration_minutes'] as int? ?? 0;
  Map<String, dynamic>? get currentQuestion =>
      _index.value < _questions.length ? _questions[_index.value] : null;
  String? get selectedLabelForCurrent =>
      currentQuestion == null ? null : _selected[currentQuestion!['vocab_id']];

  @override
  void onInit() {
    super.onInit();
    loadTopics();
    final args = Get.arguments;
    if (args is Map) startQuizWithOptions(Map<String, dynamic>.from(args));
  }

  Future<void> loadTopics() async {
    try {
      final res = await _api.get('/student/vocabulary/categories/list');
      _topics.assignAll(
        (res as List).map((row) => Map<String, dynamic>.from(row)),
      );
    } catch (_) {
      error.value = 'Chưa tải được chủ đề. Vui lòng thử lại.';
    }
  }

  Future<bool> loadQuiz({int count = 10, int? topicId}) async {
    if (_isLoading.value || submitting.value) return false;
    _isLoading.value = true;
    error.value = '';
    try {
      final res = await _api.post('/student/vocabulary/quiz/sessions', {
        ..._options,
        'count': count,
        if (topicId != null) 'topic_id': topicId,
      });
      _questions.assignAll(
        (res['questions'] as List).map((row) => Map<String, dynamic>.from(row)),
      );
      _sessionId = res['session_id'] as int?;
      _index.value = 0;
      _selected.clear();
      _result = null;
      return true;
    } catch (e) {
      error.value = e is ApiException && e.statusCode == 422
          ? 'Chưa đủ dữ liệu để tạo quiz. Thư viện cần ít nhất hai nghĩa khác nhau.'
          : 'Chưa tạo được quiz. Vui lòng kiểm tra kết nối và thử lại.';
      return false;
    } finally {
      _isLoading.value = false;
    }
  }

  Future<bool> startQuizWithOptions(Map<String, dynamic> options) async {
    if (_isLoading.value || submitting.value) return false;
    _options = Map<String, dynamic>.from(options);
    _selectedTopicId.value = options['topic_id'] as int?;
    _hasSelectedTopic.value = true;
    return loadQuiz();
  }

  Future<bool> startQuizWithTopic(int? topicId) => startQuizWithOptions({
    'scope': 'all',
    if (topicId != null) 'topic_id': topicId,
  });

  void selectAnswer(String label) {
    if (currentQuestion == null || submitting.value || _result != null) return;
    _selected[currentQuestion!['vocab_id'] as int] = label;
  }

  void next() {
    if (_index.value < _questions.length - 1) _index.value++;
  }

  void prev() {
    if (_index.value > 0) _index.value--;
  }

  Future<Map<String, int>?> finishAndSubmit() async {
    if (submitting.value || _sessionId == null) return null;
    if (_result != null) {
      return {
        'correct': _result!['correct'] as int,
        'total': _result!['total'] as int,
      };
    }
    submitting.value = true;
    error.value = '';
    try {
      final raw = await _api.post(
        '/student/vocabulary/quiz/sessions/$_sessionId/finish',
        {
          'answers': _questions
              .map(
                (question) => {
                  'vocab_id': question['vocab_id'],
                  'selected_label': _selected[question['vocab_id']],
                },
              )
              .toList(),
        },
      );
      _result = Map<String, dynamic>.from(raw);
      return {'correct': raw['correct'] as int, 'total': raw['total'] as int};
    } catch (_) {
      error.value =
          'Chưa lưu được kết quả. Câu trả lời vẫn được giữ, hãy bấm nộp lại.';
      return null;
    } finally {
      submitting.value = false;
    }
  }

  List<Map<String, dynamic>> buildAnswerDetails() =>
      ((_result?['details'] as List?) ?? [])
          .map((row) => Map<String, dynamic>.from(row))
          .toList();

  void resetToTopicSelection() {
    if (submitting.value || _isLoading.value) return;
    _hasSelectedTopic.value = false;
    _selectedTopicId.value = null;
    _questions.clear();
    _index.value = 0;
    _selected.clear();
    _options = {};
    _result = null;
    _sessionId = null;
    error.value = '';
  }
}
