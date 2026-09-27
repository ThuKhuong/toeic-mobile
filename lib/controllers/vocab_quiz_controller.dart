import '../ui/study_message.dart';
import 'package:get/get.dart';
import '../core/api_client.dart';

class VocabQuizController extends GetxController {
  final ApiClient _api = ApiClient();

  final _isLoading = false.obs;
  final _questions = <Map<String, dynamic>>[].obs;
  final _index = 0.obs;
  final _selected = <int, String>{}.obs;
  final _topics = <Map<String, dynamic>>[].obs;
  final Rxn<int> _selectedTopicId = Rxn<int>();
  final _hasSelectedTopic = false.obs;
  DateTime? _startedAt;
  int _lastDurationMin = 0;

  bool get isLoading => _isLoading.value;
  List<Map<String, dynamic>> get questions => _questions;
  int get currentIndex => _index.value;
  Map<int, String> get selected => _selected;
  List<Map<String, dynamic>> get topics => _topics;
  int? get selectedTopicId => _selectedTopicId.value;
  bool get hasSelectedTopic => _hasSelectedTopic.value;

  Map<String, dynamic>? get currentQuestion {
    if (_questions.isEmpty || _index.value >= _questions.length) return null;
    return _questions[_index.value];
  }

  @override
  void onInit() {
    super.onInit();
    // Chỉ tải danh sách chủ đề, không tự động load quiz
    loadTopics();
  }

  Future<void> loadTopics() async {
    try {
      final res = await _api.get('/student/vocabulary/categories/list');
      if (res is List) {
        _topics.assignAll(List<Map<String, dynamic>>.from(res));
      }
    } catch (_) {
      // bỏ qua lỗi, vẫn có thể chơi quiz ngẫu nhiên
    }
  }

  Future<void> loadQuiz({int count = 10, int? topicId}) async {
    try {
      _isLoading.value = true;
      final effectiveTopicId = topicId ?? _selectedTopicId.value;
      final buffer = StringBuffer(
        '/student/vocabulary/quiz?count=$count&lang=vi',
      );
      if (effectiveTopicId != null) {
        buffer.write('&topic_id=$effectiveTopicId');
      }
      final res = await _api.get(buffer.toString());
      if (res is Map && res['questions'] is List) {
        _questions.assignAll(List<Map<String, dynamic>>.from(res['questions']));
        _index.value = 0;
        _selected.clear();
        _startedAt = DateTime.now();
        return;
      }
    } catch (e) {
      // Fallback: tự sinh quiz từ dữ liệu từ vựng đã có
      try {
        final data = await _api.get('/student/vocabulary');
        List<Map<String, dynamic>> words = [];
        if (data is Map && data['data'] is List) {
          words = List<Map<String, dynamic>>.from(data['data']);
        } else if (data is List) {
          words = List<Map<String, dynamic>>.from(data);
        }
        words.shuffle();
        final pick = words.take(count).toList();
        final labels = ['A', 'B', 'C', 'D'];
        final gen = <Map<String, dynamic>>[];
        for (final r in pick) {
          final correct = r['meaning_vi'] ?? r['meaning_en'] ?? '';
          final distractPool = words
              .where((w) => w != r)
              .map((w) => w['meaning_vi'] ?? w['meaning_en'])
              .where((t) => t != null && t.toString().isNotEmpty)
              .cast<String>()
              .toList();
          distractPool.shuffle();
          final choicesTexts = [correct, ...distractPool.take(3)]
              .where((t) => t != null && t.toString().isNotEmpty)
              .cast<String>()
              .toList();
          while (choicesTexts.length < 4) {
            choicesTexts.add(r['word'] ?? '');
          }
          final shuffled = List<String>.from(choicesTexts)..shuffle();
          final correctIdx = shuffled.indexOf(correct);
          // Parse vocab_id an toàn
          int? vocabId;
          if (r['vocab_id'] is int) {
            vocabId = r['vocab_id'] as int;
          } else if (r['vocab_id'] is String) {
            vocabId = int.tryParse(r['vocab_id'] as String);
          }
          gen.add({
            'vocab_id': vocabId ?? gen.length,
            'word': r['word'] ?? '',
            'prompt': 'Nghĩa đúng của từ "${r['word'] ?? ''}" là gì?',
            'choices': List.generate(
              4,
              (i) => {'label': labels[i], 'text': shuffled[i]},
            ),
            'correct_label': labels[(correctIdx >= 0 ? correctIdx : 0)],
          });
        }
        _questions.assignAll(gen);
        _index.value = 0;
        _selected.clear();
        _startedAt = DateTime.now();
        return;
      } catch (e2) {
        studyMessage(
          'Lỗi',
          'Không thể tải quiz: $e2',
          snackPosition: SnackPosition.TOP,
        );
      }
    } finally {
      _isLoading.value = false;
    }
  }

  Future<void> startQuizWithTopic(int? topicId) async {
    _selectedTopicId.value = topicId;
    _hasSelectedTopic.value = true;
    await loadQuiz();
  }

  void selectAnswer(String label) {
    final q = currentQuestion;
    if (q == null) return;
    // Parse vocab_id an toàn
    int? id;
    if (q['vocab_id'] is int) {
      id = q['vocab_id'] as int;
    } else if (q['vocab_id'] is String) {
      id = int.tryParse(q['vocab_id'] as String);
    }
    if (id != null) {
      _selected[id] = label;
    }
  }

  void next() {
    if (_index.value < _questions.length - 1) {
      _index.value++;
    }
  }

  void prev() {
    if (_index.value > 0) {
      _index.value--;
    }
  }

  String? get selectedLabelForCurrent {
    final q = currentQuestion;
    if (q == null) return null;
    // Parse vocab_id an toàn
    int? id;
    if (q['vocab_id'] is int) {
      id = q['vocab_id'] as int;
    } else if (q['vocab_id'] is String) {
      id = int.tryParse(q['vocab_id'] as String);
    }
    return id != null ? _selected[id] : null;
  }

  Future<Map<String, int>> finishAndSubmit() async {
    int correct = 0;
    for (final q in _questions) {
      // Parse vocab_id an toàn
      int? id;
      if (q['vocab_id'] is int) {
        id = q['vocab_id'] as int;
      } else if (q['vocab_id'] is String) {
        id = int.tryParse(q['vocab_id'] as String);
      }
      if (id == null) continue;
      final sel = _selected[id];
      if (sel != null && sel == q['correct_label']) correct++;
    }
    final total = _questions.length;
    final end = DateTime.now();
    final minutes = _startedAt != null
        ? end.difference(_startedAt!).inMinutes
        : 1;
    final duration = minutes > 0 ? minutes : 1;
    _lastDurationMin = duration;

    return {'correct': correct, 'total': total};
  }

  List<Map<String, dynamic>> buildAnswerDetails() {
    final out = <Map<String, dynamic>>[];
    for (final q in _questions) {
      // Parse vocab_id an toàn
      int? id;
      if (q['vocab_id'] is int) {
        id = q['vocab_id'] as int;
      } else if (q['vocab_id'] is String) {
        id = int.tryParse(q['vocab_id'] as String);
      }
      if (id == null) continue;
      final sel = _selected[id];
      out.add({
        'vocab_id': id,
        'word': q['word'],
        'correct_label': q['correct_label'],
        'selected_label': sel,
        'choices': q['choices'],
        'is_correct': sel != null && sel == q['correct_label'],
      });
    }
    return out;
  }

  int get lastDurationMinutes => _lastDurationMin;

  void resetToTopicSelection() {
    _hasSelectedTopic.value = false;
    _selectedTopicId.value = null;
    _questions.clear();
    _index.value = 0;
    _selected.clear();
    _isLoading.value = false;
  }
}
