import '../ui/study_message.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';
import '../core/api_client.dart';
import 'package:get_storage/get_storage.dart';
import '../screens/attempt_results_screen.dart';
import 'package:flutter/foundation.dart';
import 'dart:io' show Platform;

class TestController extends GetxController {
  final ApiClient _apiClient;
  final GetStorage _storage;
  final AudioPlayer _audioPlayer;
  TestController({
    ApiClient? apiClient,
    GetStorage? storage,
    AudioPlayer? audioPlayer,
  }) : _apiClient = apiClient ?? ApiClient(),
       _storage = storage ?? GetStorage(),
       _audioPlayer = audioPlayer ?? AudioPlayer();

  // Observable states
  final _isLoading = false.obs;
  final _tests =
      <Map<String, dynamic>>[].obs; // Tests từ backend (đã được filter)
  final _currentTest = Rxn<Map<String, dynamic>>();
  final _questions = <Map<String, dynamic>>[].obs;
  final _currentQuestionIndex = 0.obs;
  final _selectedAnswers = <int, String>{}.obs;
  final _attemptId = Rxn<int>();
  Timer? _timer;
  Future<void> _saveQueue = Future.value();
  int _saveVersion = 0;
  final syncMessage = ''.obs;
  bool _paused = false;
  DateTime? _deadline;
  DateTime? _lastTick;
  String get _draftKey => 'attempt_progress_${_attemptId.value}';

  Future<bool> saveProgress() async {
    if (!isTestActive || _attemptId.value == null || _submissionCompleted) {
      return true;
    }
    _recordQuestionTime();
    final data = <String, dynamic>{
      'current_index': currentQuestionIndex,
      'elapsed_seconds': (_initialTimeSeconds.value - timeRemaining).clamp(
        0,
        _initialTimeSeconds.value,
      ),
      'answers': List.generate(
        _questions.length,
        (i) => {
          'question_id': _questions[i]['question_id'],
          'user_answer': _selectedAnswers[i],
          'time_spent': (_questionMilliseconds[i] ?? 0) ~/ 1000,
        },
      ),
    };
    final id = _attemptId.value!;
    final key = _draftKey;
    final version = ++_saveVersion;
    syncMessage.value = 'Đang lưu tiến độ…';
    await _storage.write(key, data);
    bool saved = false;
    _saveQueue = _saveQueue.catchError((_) {}).then((_) async {
      // A newer full snapshot includes these edits; avoid a long offline queue.
      if (version != _saveVersion) return;
      try {
        await _apiClient.put('/tests/attempts/$id/progress', data);
        if (version == _saveVersion) await _storage.remove(key);
        syncMessage.value = 'Đã lưu tiến độ';
        saved = true;
      } catch (_) {
        syncMessage.value = 'Chưa đồng bộ — tiến độ đang lưu trên máy';
      }
    });
    await _saveQueue;
    return saved;
  }

  Future<void> pauseAttempt() async {
    if (!isTestActive || _paused) return;
    _paused = true;
    _timer?.cancel();
    final saving = saveProgress();
    _questionOpenedAt = null;
    unawaited(stopAudio());
    await saving;
  }

  void continueActive() {
    if (!isTestActive || !_paused) return;
    _paused = false;
    _questionOpenedAt = DateTime.now();
    _startTimer();
  }

  Future<void> resumeAttempt(int id) async {
    if (isLoading || isSubmitting) return;
    _isLoading.value = true;
    try {
      _timer?.cancel();
      await stopAudio();
      await _saveQueue;
      _attemptId.value = id;
      final cached = _storage.read(_draftKey);
      if (cached is Map) {
        try {
          await _apiClient.put(
            '/tests/attempts/$id/progress',
            Map<String, dynamic>.from(cached),
          );
          await _storage.remove(_draftKey);
        } on ApiException catch (e) {
          if (e.statusCode != 409) rethrow;
        }
      }
      final data = await _apiClient.get('/tests/attempts/$id/resume');
      if (data['completed'] == true) {
        await _storage.remove(_draftKey);
        _isTestActive.value = false;
        final result = await _apiClient.get('/tests/attempts/$id/results');
        Get.to(
          () => AttemptResultsScreen(result: Map<String, dynamic>.from(result)),
        );
        return;
      }
      _currentTest.value = Map<String, dynamic>.from(data['test']);
      _questions.assignAll(
        (data['questions'] as List).map((q) => Map<String, dynamic>.from(q)),
      );
      _selectedAnswers.clear();
      _questionMilliseconds.clear();
      for (var i = 0; i < _questions.length; i++) {
        final q = _questions[i];
        if (q['user_answer'] != null) {
          _selectedAnswers[i] = q['user_answer'].toString();
        }
        _questionMilliseconds[i] =
            (int.tryParse(q['time_spent'].toString()) ?? 0) * 1000;
      }
      _currentQuestionIndex.value =
          (int.tryParse(data['current_index'].toString()) ?? 0).clamp(
            0,
            _questions.length - 1,
          );
      _initialTimeSeconds.value =
          int.tryParse(data['duration_seconds'].toString()) ?? 3600;
      _timeRemaining.value =
          int.tryParse(data['remaining_seconds'].toString()) ??
          _initialTimeSeconds.value;
      _deadline = data['deadline_at'] == null
          ? null
          : DateTime.now().add(Duration(seconds: timeRemaining));
      _submissionCompleted = false;
      _answersSaved = false;
      _paused = false;
      _questionOpenedAt = DateTime.now();
      _isTestActive.value = true;
      syncMessage.value = 'Đã khôi phục bài làm';
      _startTimer();
    } catch (e) {
      studyMessage('Không thể tiếp tục', e.toString());
    } finally {
      _isLoading.value = false;
    }
  }

  final _isSubmitting = false.obs;
  bool _submissionCompleted = false;
  bool _answersSaved = false;
  DateTime? _questionOpenedAt;
  final Map<int, int> _questionMilliseconds = {};
  void _recordQuestionTime() {
    final opened = _questionOpenedAt;
    if (opened != null) {
      final index = _currentQuestionIndex.value;
      _questionMilliseconds[index] =
          (_questionMilliseconds[index] ?? 0) +
          DateTime.now().difference(opened).inMilliseconds;
    }
    _questionOpenedAt = DateTime.now();
  }

  final _initialTimeSeconds = 0.obs;
  final _timeRemaining = 0.obs;
  final _isTestActive = false.obs;
  final _showConfidenceDialog = false.obs;
  final _selectedPart = Rxn<int>(); // null = all, 1-7 = part number
  final _isPlayingAudio = false.obs;
  final _currentAudioUrl = Rxn<String>();
  final _audioDuration = Duration.zero.obs;
  final _audioPosition = Duration.zero.obs;

  // Getters
  bool get isSubmitting => _isSubmitting.value;
  bool get isLoading => _isLoading.value;
  List<Map<String, dynamic>> get tests => _tests;
  int? get selectedPart => _selectedPart.value;
  Map<String, dynamic>? get currentTest => _currentTest.value;
  List<Map<String, dynamic>> get questions => _questions;
  int get currentQuestionIndex => _currentQuestionIndex.value;
  Map<int, String> get selectedAnswers => _selectedAnswers;
  int get timeRemaining => _timeRemaining.value;
  bool get isTestActive => _isTestActive.value;
  bool get showConfidenceDialog => _showConfidenceDialog.value;
  bool get isPlayingAudio => _isPlayingAudio.value;
  String? get currentAudioUrl => _currentAudioUrl.value;
  Duration get audioDuration => _audioDuration.value;
  Duration get audioPosition => _audioPosition.value;
  int get answeredCount => _selectedAnswers.entries
      .where((e) => (e.value.toString()).isNotEmpty)
      .length;

  // Setters
  set currentQuestionIndex(int value) => goToQuestion(value);
  set timeRemaining(int value) => _timeRemaining.value = value;
  set isTestActive(bool value) => _isTestActive.value = value;

  Map<String, dynamic>? get currentQuestion {
    if (_questions.isNotEmpty &&
        _currentQuestionIndex.value < _questions.length) {
      return _questions[_currentQuestionIndex.value];
    }
    return null;
  }

  double get progressPercentage {
    if (_questions.isEmpty) return 0.0;
    return (_currentQuestionIndex.value + 1) / _questions.length;
  }

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    final part = args is Map ? args['part'] : null;
    _selectedPart.value = part is int && part >= 1 && part <= 7 ? part : null;
    loadTests(part: _selectedPart.value);
  }

  @override
  void onClose() {
    _timer?.cancel();
    _audioPlayer.dispose();
    super.onClose();
  }

  // Build full audio URL from relative path
  String _buildAudioUrl(String? audioPath) {
    if (audioPath == null || audioPath.isEmpty) return '';

    // Nếu đã là full URL, return luôn
    if (audioPath.startsWith('http://') ||
        audioPath.startsWith('https://') ||
        audioPath.startsWith('data:')) {
      return audioPath;
    }

    // Build full URL từ base URL
    final override = _storage.read('api_base_url');
    String baseUrl;

    const configured = String.fromEnvironment('API_BASE_URL');
    if (configured.isNotEmpty) {
      baseUrl = configured.replaceAll('/api', '');
    } else if (override is String && override.isNotEmpty) {
      baseUrl = override.replaceAll('/api', '');
    } else {
      if (kIsWeb) {
        baseUrl = 'http://localhost:3000';
      } else if (Platform.isAndroid) {
        baseUrl = 'http://10.0.2.2:3000';
      } else {
        baseUrl = 'http://localhost:3000';
      }
    }

    // Đảm bảo audioPath bắt đầu bằng /
    final path = audioPath.startsWith('/') ? audioPath : '/$audioPath';
    return '$baseUrl$path';
  }

  // Phát audio cho câu hỏi listening
  Future<void> playAudio(String? audioPath) async {
    if (audioPath == null || audioPath.isEmpty) {
      studyMessage(
        'Lỗi',
        'Không có file audio',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red[100],
        colorText: Colors.red[800],
      );
      return;
    }

    try {
      // Nếu đang phát cùng audio, pause/resume
      if (_currentAudioUrl.value == audioPath) {
        if (_isPlayingAudio.value) {
          await _audioPlayer.pause();
          _isPlayingAudio.value = false;
        } else {
          await _audioPlayer.play();
          _isPlayingAudio.value = true;
        }
        return;
      }

      // Dừng audio hiện tại nếu có
      await _audioPlayer.stop();
      _audioPosition.value = Duration.zero;
      _audioDuration.value = Duration.zero;

      _currentAudioUrl.value = audioPath;
      final fullUrl = _buildAudioUrl(audioPath);

      await _audioPlayer.setUrl(fullUrl);
      await _audioPlayer.setVolume(1.0);

      // Lắng nghe duration
      _audioPlayer.durationStream.listen((duration) {
        if (duration != null) {
          _audioDuration.value = duration;
        }
      });

      // Lắng nghe position
      _audioPlayer.positionStream.listen((position) {
        _audioPosition.value = position;
      });

      // Lắng nghe khi audio kết thúc
      _audioPlayer.playerStateStream.listen((state) {
        if (state.processingState == ProcessingState.completed) {
          _isPlayingAudio.value = false;
          _audioPosition.value = Duration.zero;
        } else if (state.playing) {
          _isPlayingAudio.value = true;
        } else {
          _isPlayingAudio.value = false;
        }
      });

      await _audioPlayer.play();
      _isPlayingAudio.value = true;
    } catch (e) {
      _isPlayingAudio.value = false;
      _currentAudioUrl.value = null;
      _audioPosition.value = Duration.zero;
      _audioDuration.value = Duration.zero;
      studyMessage(
        'Lỗi',
        'Không thể phát audio: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red[100],
        colorText: Colors.red[800],
      );
    }
  }

  // Seek audio to specific position
  Future<void> seekAudio(Duration position) async {
    try {
      await _audioPlayer.seek(position);
    } catch (e) {
      // Ignore errors
    }
  }

  // Dừng audio
  Future<void> stopAudio() async {
    try {
      await _audioPlayer.stop();
      _isPlayingAudio.value = false;
      _currentAudioUrl.value = null;
      _audioPosition.value = Duration.zero;
      _audioDuration.value = Duration.zero;
    } catch (e) {
      // Ignore errors
    }
  }

  // Format duration to MM:SS
  String formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  Future<void> loadTests({int? part}) async {
    try {
      _isLoading.value = true;

      // Dùng queryParameters thay vì build URL string
      Map<String, dynamic>? queryParams;
      if (part != null && part >= 1 && part <= 7) {
        queryParams = {'part': part};
      }

      final response = await _apiClient.get(
        '/tests',
        queryParameters: queryParams,
      );

      if (response is List) {
        _tests.assignAll(response.cast<Map<String, dynamic>>());
      }
    } catch (e) {
      studyMessage(
        'Error',
        'Không thể tải danh sách bài test: $e',
        snackPosition: SnackPosition.TOP,
      );
    } finally {
      _isLoading.value = false;
    }
  }

  void setFilter(int? partNumber) {
    _selectedPart.value = partNumber;
    // Gọi lại API với part được chọn để backend filter
    loadTests(part: partNumber);
  }

  Future<void> startTest(Map<String, dynamic> test) async {
    if (_isLoading.value || _isSubmitting.value) return;
    try {
      _isLoading.value = true;
      _currentTest.value = test;

      final testId = test['test_id'];
      _timer?.cancel();
      _attemptId.value = null;
      _isTestActive.value = false;
      _submissionCompleted = false;
      _answersSaved = false;
      _questionMilliseconds.clear();
      final response = await _apiClient.post('/tests/$testId/attempt', {});
      if (response is! Map ||
          response['attempt_id'] == null ||
          response['questions'] is! List) {
        throw StateError('Phản hồi bắt đầu bài thi không hợp lệ');
      }
      _isLoading.value = false;
      await resumeAttempt(int.parse(response['attempt_id'].toString()));
    } catch (e) {
      studyMessage(
        'Error',
        'Không thể bắt đầu bài test: $e',
        snackPosition: SnackPosition.TOP,
      );
    } finally {
      _isLoading.value = false;
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _lastTick = DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!_isTestActive.value) {
        timer.cancel();
        return;
      }
      final now = DateTime.now();
      _timeRemaining.value = _deadline != null
          ? _deadline!
                .difference(now)
                .inSeconds
                .clamp(0, _initialTimeSeconds.value)
          : (_timeRemaining.value - now.difference(_lastTick!).inSeconds).clamp(
              0,
              _initialTimeSeconds.value,
            );
      _lastTick = _lastTick!.add(
        Duration(seconds: now.difference(_lastTick!).inSeconds),
      );
      if (timer.tick % 10 == 0) unawaited(saveProgress());
      if (_timeRemaining.value <= 0) {
        timer.cancel();
        submitTest();
      }
    });
  }

  void selectAnswer(String answer) {
    if (_isSubmitting.value || _answersSaved || _paused || !isTestActive) {
      return;
    }
    _selectedAnswers[_currentQuestionIndex.value] = answer;
    unawaited(saveProgress());
  }

  void nextQuestion() {
    if (_paused || isSubmitting) return;
    if (_currentQuestionIndex.value < _questions.length - 1) {
      _recordQuestionTime();
      _currentQuestionIndex.value++;
      unawaited(saveProgress());
    }
  }

  void previousQuestion() {
    if (_paused || isSubmitting) return;
    if (_currentQuestionIndex.value > 0) {
      _recordQuestionTime();
      _currentQuestionIndex.value--;
      unawaited(saveProgress());
    }
  }

  void goToQuestion(int index) {
    if (_paused || isSubmitting) return;
    if (index >= 0 && index < _questions.length) {
      _recordQuestionTime();
      _currentQuestionIndex.value = index;
      unawaited(saveProgress());
    }
  }

  Future<void> submitTest() async {
    if (_isSubmitting.value || _attemptId.value == null) return;
    _isSubmitting.value = true;
    _timer?.cancel();
    _recordQuestionTime();
    try {
      await stopAudio();
      final attemptId = _attemptId.value!;
      if (!_submissionCompleted) {
        final saved = await saveProgress();
        if (!saved &&
            !(_deadline != null && DateTime.now().isAfter(_deadline!))) {
          throw StateError(
            'Chưa lưu được đáp án. Kiểm tra kết nối rồi nộp lại.',
          );
        }
      }
      if (!_submissionCompleted) {
        await _apiClient.put('/tests/attempts/$attemptId/complete', {});
        _submissionCompleted = true;
        await _storage.remove(_draftKey);
      }
      final response = await _apiClient.get(
        '/tests/attempts/$attemptId/results',
      );

      final answers = (response['answers'] as List)
          .map((a) => Map<String, dynamic>.from(a))
          .toList();
      _questions.assignAll(answers);
      _selectedAnswers.clear();
      for (int i = 0; i < answers.length; i++) {
        final answer = answers[i]['user_answer'];
        if (answer != null) _selectedAnswers[i] = answer.toString();
      }
      _isTestActive.value = false;
      Get.to(
        () => AttemptResultsScreen(result: Map<String, dynamic>.from(response)),
      );
    } catch (e) {
      studyMessage(
        'Error',
        'Chưa lấy được kết quả. Bài làm được giữ lại; hãy bấm nộp lại. $e',
        snackPosition: SnackPosition.TOP,
      );
      if (!_submissionCompleted && !_paused && timeRemaining > 0) _startTimer();
    } finally {
      _isSubmitting.value = false;
    }
  }

  void exitTest() async {
    await pauseAttempt();
    _timer?.cancel();
    // Dừng audio khi thoát bài test
    await stopAudio();
    _isTestActive.value = false;
    _currentTest.value = null;
    _questions.clear();
    _selectedAnswers.clear();
    Get.back();
  }

  Future<void> resetTest() async {
    if (isTestActive) await pauseAttempt();
    _timer?.cancel();
    _isTestActive.value = false;
    _attemptId.value = null;
    // Dừng audio khi reset bài test
    await stopAudio();
    _currentTest.value = null;
    _questions.clear();
    _selectedAnswers.clear();
    _currentQuestionIndex.value = 0;
    _timeRemaining.value = 0;
  }

  String formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  void startDemoTest(Map<String, dynamic> test) {
    _currentTest.value = test;
    _currentQuestionIndex.value = 0;
    _selectedAnswers.clear();
    _timeRemaining.value = (test['duration_minutes'] ?? 10) * 60;
    _isTestActive.value = true;
    _showConfidenceDialog.value = false;

    _startTimer();
  }
}
