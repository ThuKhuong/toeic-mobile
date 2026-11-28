import '../ui/study_message.dart';
import 'dart:async';
import 'dart:convert';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';
import '../core/api_client.dart';
import 'package:get_storage/get_storage.dart';
import '../screens/attempt_results_screen.dart';
import '../core/api_config.dart';
import '../services/learning_event_queue.dart';

class TestController extends GetxController {
  final ApiClient _apiClient;
  final GetStorage _storage;
  final AudioPlayer _audioPlayer;
  late final LearningEventQueue _events;
  late final bool _ownsEvents;
  final eventSyncMessage = ''.obs;
  int _progressRevision = 0;
  late final int? _contextUserId;
  late final String _contextRealm;
  bool get _sameContext =>
      _storedUserId == _contextUserId &&
      resolveApiBaseUrl(storedBaseUrl: _storage.read('api_base_url')) ==
          _contextRealm;
  void _eventStatus(String value) {
    if (!isClosed) eventSyncMessage.value = value;
  }

  TestController({
    ApiClient? apiClient,
    GetStorage? storage,
    AudioPlayer? audioPlayer,
    LearningEventQueue? learningEvents,
  }) : _apiClient = apiClient ?? ApiClient(),
       _storage = storage ?? GetStorage(),
       _audioPlayer = audioPlayer ?? AudioPlayer() {
    _contextUserId = _storedUserId;
    _contextRealm = resolveApiBaseUrl(
      storedBaseUrl: _storage.read('api_base_url'),
    );
    _ownsEvents =
        learningEvents == null && (apiClient != null || storage != null);
    _events =
        learningEvents ??
        (_ownsEvents
            ? LearningEventQueue.forApp(api: _apiClient, storage: _storage)
            : LearningEventQueue.instance);
    _events.addListener(_eventStatus);
    unawaited(_events.flush());
  }

  void _event(String type, {Map<String, dynamic> payload = const {}}) {
    final q = currentQuestion;
    if (!_sameContext || _attemptId.value == null || q == null) return;
    unawaited(
      _events.enqueue(
        type,
        attemptId: _attemptId.value,
        questionId: int.tryParse('${q['question_id']}'),
        questionVersion: q['question_version']?.toString(),
        payload: payload,
      ),
    );
  }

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
  int _audioRequest = 0;
  bool _audioEventRecorded = false;
  StreamSubscription<Duration?>? _durationSubscription;
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<PlayerState>? _playerSubscription;
  Future<void> _saveQueue = Future.value();
  int _saveVersion = 0;
  final syncMessage = ''.obs;
  bool _paused = false;
  DateTime? _deadline;
  DateTime? _lastTick;
  static String scopedStorageKey(
    String kind,
    int userId,
    String apiBaseUrl, {
    int? attemptId,
  }) =>
      '${kind}_v2_${base64Url.encode(utf8.encode(apiBaseUrl))}_$userId${attemptId == null ? '' : '_$attemptId'}';
  int? get _storedUserId {
    final user = _storage.read('user');
    return user is Map ? int.tryParse('${user['user_id']}') : null;
  }

  String get _draftKey => _contextUserId == null
      ? 'attempt_progress_${_attemptId.value}'
      : scopedStorageKey(
          'attempt_progress',
          _contextUserId,
          _contextRealm,
          attemptId: _attemptId.value,
        );
  String? get _activeAttemptKey {
    return _contextUserId != null
        ? scopedStorageKey('active_attempt', _contextUserId, _contextRealm)
        : null;
  }

  int? get resumableAttemptId {
    if (!_sameContext) return null;
    final key = _activeAttemptKey;
    return key == null ? null : int.tryParse('${_storage.read(key)}');
  }

  Future<void> _rememberAttempt(int id) async {
    final key = _activeAttemptKey;
    if (key != null) await _storage.write(key, id);
  }

  Future<void> _forgetAttempt() async {
    final key = _activeAttemptKey;
    if (key != null && resumableAttemptId == _attemptId.value) {
      await _storage.remove(key);
    }
  }

  Future<bool> saveProgress() async {
    if (!_sameContext) {
      syncMessage.value =
          'Tài khoản hoặc máy chủ đã đổi; bản nháp cũ được giữ lại.';
      return false;
    }
    if (!isTestActive || _attemptId.value == null || _submissionCompleted) {
      return true;
    }
    _recordQuestionTime();
    final data = <String, dynamic>{
      'progress_revision': ++_progressRevision,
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
    await _events.drainToDisk();
    bool saved = false;
    _saveQueue = _saveQueue.catchError((_) {}).then((_) async {
      // A newer full snapshot includes these edits; avoid a long offline queue.
      if (version != _saveVersion) return;
      if (!_sameContext) return;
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
    if (!_sameContext) return;
    if (!isTestActive || !_paused) return;
    _paused = false;
    _questionOpenedAt = DateTime.now();
    _startTimer();
  }

  Future<void> resumeAttempt(int id) async {
    if (!_sameContext) return;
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
          await _storage.write(
            '${_draftKey}_conflict_${DateTime.now().toUtc().microsecondsSinceEpoch}',
            Map<String, dynamic>.from(cached),
          );
          studyMessage(
            'Tiến độ cần đối chiếu',
            'Bản nháp chưa được server chấp nhận đã được giữ riêng trên máy. Bài được mở theo tiến độ server.',
          );
        }
      }
      final data = await _apiClient.get('/tests/attempts/$id/resume');
      if (data['completed'] == true) {
        await _storage.remove(_draftKey);
        await _forgetAttempt();
        _isTestActive.value = false;
        final result = await _apiClient.get('/tests/attempts/$id/results');
        Get.to(
          () => AttemptResultsScreen(result: Map<String, dynamic>.from(result)),
        );
        return;
      }
      _currentTest.value = Map<String, dynamic>.from(data['test']);
      _progressRevision = [
        int.tryParse('${data['progress_revision']}') ?? 0,
        cached is Map ? int.tryParse('${cached['progress_revision']}') ?? 0 : 0,
      ].reduce((a, b) => a > b ? a : b);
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
      await _rememberAttempt(id);
      if (isClosed) return;
      syncMessage.value = '';
      if (_selectedAnswers.isNotEmpty) {
        studyMessage(
          'Tiếp tục bài làm',
          'đã khôi phục ${_selectedAnswers.length} câu bạn làm trước đó',
          duration: const Duration(seconds: 3),
        );
      }
      _startTimer();
      _event(
        'QUESTION_VIEWED',
        payload: {
          'reason': 'start_or_resume',
          'position': currentQuestionIndex,
        },
      );
      unawaited(_events.flush());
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
  }

  @override
  void onReady() {
    super.onReady();
    if (!isClosed) loadTests(part: _selectedPart.value);
  }

  @override
  void onClose() {
    _events.removeListener(_eventStatus);
    if (_ownsEvents) _events.dispose();
    _timer?.cancel();
    _audioRequest++;
    _durationSubscription?.cancel();
    _positionSubscription?.cancel();
    _playerSubscription?.cancel();
    _audioPlayer.dispose();
    super.onClose();
  }

  // Build full audio URL from relative path
  String _buildAudioUrl(String? audioPath) => resolveMediaUrl(
    audioPath,
    apiBaseUrl: resolveApiBaseUrl(storedBaseUrl: _storage.read('api_base_url')),
  );

  void _watchAudio() {
    _durationSubscription ??= _audioPlayer.durationStream.listen((duration) {
      if (!isClosed && duration != null) _audioDuration.value = duration;
    });
    _positionSubscription ??= _audioPlayer.positionStream.listen((position) {
      if (!isClosed) _audioPosition.value = position;
    });
    _playerSubscription ??= _audioPlayer.playerStateStream.listen((state) {
      if (!isClosed) {
        if (!state.playing ||
            state.processingState == ProcessingState.completed) {
          _audioEventRecorded = false;
        }
        _isPlayingAudio.value =
            state.playing && state.processingState != ProcessingState.completed;
        if (!_audioEventRecorded &&
            state.playing &&
            state.processingState == ProcessingState.ready &&
            _currentAudioUrl.value == _questionAudio(currentQuestion)) {
          _audioEventRecorded = true;
          _event(
            'AUDIO_PLAYED',
            payload: {
              'audio_url': _currentAudioUrl.value,
              'position_ms': _audioPosition.value.inMilliseconds,
            },
          );
        }
      }
    });
  }

  void _audioError(Object error, int request) {
    if (isClosed || request != _audioRequest) return;
    _isPlayingAudio.value = false;
    _currentAudioUrl.value = null;
    _audioPosition.value = Duration.zero;
    _audioDuration.value = Duration.zero;
    studyMessage('Lỗi', 'Không thể phát audio. Vui lòng thử lại.');
  }

  Future<void> _play(int request) async {
    try {
      await _audioPlayer.play();
    } catch (error) {
      _audioError(error, request);
    }
  }

  Future<void> playAudio(String? audioPath) async {
    if (audioPath == null || audioPath.trim().isEmpty) return;
    final request = ++_audioRequest;
    try {
      _watchAudio();
      if (_currentAudioUrl.value == audioPath) {
        final ended =
            _audioPlayer.processingState == ProcessingState.completed ||
            (_audioDuration.value > Duration.zero &&
                _audioPosition.value >= _audioDuration.value);
        if (ended) {
          // A completed player can still have playing=true. Pause before
          // seeking so the following play starts a fresh playback session.
          await _audioPlayer.pause();
          if (request != _audioRequest || isClosed) return;
          await _audioPlayer.seek(Duration.zero);
          if (request != _audioRequest || isClosed) return;
          _audioPosition.value = Duration.zero;
        } else if (_isPlayingAudio.value) {
          await _audioPlayer.pause();
          if (request == _audioRequest) _isPlayingAudio.value = false;
          return;
        }
      } else {
        _isPlayingAudio.value = false;
        await _audioPlayer.stop();
        if (request != _audioRequest || isClosed) return;
        _audioPosition.value = Duration.zero;
        _audioDuration.value = Duration.zero;
        _currentAudioUrl.value = audioPath;
        final duration = await _audioPlayer.setUrl(_buildAudioUrl(audioPath));
        if (request != _audioRequest || isClosed) return;
        _audioDuration.value = duration ?? Duration.zero;
        await _audioPlayer.setVolume(1.0);
      }
      if (request != _audioRequest || isClosed) return;
      _isPlayingAudio.value = true;
      unawaited(_play(request));
    } catch (error) {
      _audioError(error, request);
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
    _audioRequest++;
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
    if (!_sameContext) return;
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
    if (!_sameContext) return;
    if (_isSubmitting.value || _answersSaved || _paused || !isTestActive) {
      return;
    }
    final previous = _selectedAnswers[_currentQuestionIndex.value];
    if (previous == answer) return;
    _event(
      previous == null ? 'ANSWER_SUBMITTED' : 'ANSWER_CHANGED',
      payload: {'previous_answer': previous, 'new_answer': answer},
    );
    _selectedAnswers[_currentQuestionIndex.value] = answer;
    unawaited(saveProgress());
  }

  String? _questionAudio(Map<String, dynamic>? question) {
    if (question == null || ![1, 2, 3, 4].contains(question['part_number'])) {
      return null;
    }
    final path = (question['material_audio'] ?? question['audio_url'])
        ?.toString()
        .trim();
    return path == null || path.isEmpty ? null : path;
  }

  String? _readingPassageKey(Map<String, dynamic> q) {
    if ('${q['part_number']}' == '7' && q['group_id'] != null) {
      return 'group_id:${q['group_id']}';
    }
    for (final field in [
      'passage_id',
      'group_id',
      'passage_image_url',
      'image_url',
      'group_image_url',
    ]) {
      final value = q[field]?.toString().trim() ?? '';
      if (value.isNotEmpty) return '$field:$value';
    }
    final passages = q['passages'] as List? ?? [];
    if (passages.isEmpty) return null;
    final values = passages
        .map((p) => p['passage_id'] ?? p['image_url'])
        .toList();
    if (values.any((value) => value == null)) return null;
    return 'passages:${values.join('|')}';
  }

  // Adjacent questions share one listening group or reading passage page.
  List<int> get visibleQuestionIndices {
    final index = currentQuestionIndex;
    if (index < 0 || index >= _questions.length) return [];
    final q = _questions[index];
    final audio = _questionAudio(q);
    final part = '${q['part_number']}';
    final isReadingGroup = part == '6' || part == '7';
    final passageKey = isReadingGroup ? _readingPassageKey(q) : null;
    if (isReadingGroup
        ? passageKey == null
        : (!['3', '4'].contains(part) || audio == null)) {
      return [index];
    }
    bool same(int other) {
      final candidate = _questions[other];
      if (isReadingGroup) {
        return '${candidate['part_number']}' == part &&
            _readingPassageKey(candidate) == passageKey;
      }
      return '${candidate['part_number']}' == part &&
          _questionAudio(candidate) == audio &&
          candidate['group_id'] == q['group_id'];
    }

    var first = index;
    var last = index;
    while (first > 0 && same(first - 1)) {
      first--;
    }
    while (last + 1 < _questions.length && same(last + 1)) {
      last++;
    }
    return [for (var i = first; i <= last; i++) i];
  }

  void selectAnswerAt(int index, String answer) {
    if (!visibleQuestionIndices.contains(index)) return;
    goToQuestion(index);
    selectAnswer(answer);
  }

  void nextQuestion() => goToQuestion(visibleQuestionIndices.last + 1);
  void previousQuestion() => goToQuestion(visibleQuestionIndices.first - 1);

  void goToQuestion(int index) {
    if (_paused ||
        isSubmitting ||
        !isTestActive ||
        index == currentQuestionIndex ||
        index < 0 ||
        index >= _questions.length) {
      return;
    }
    final previousAudio = _questionAudio(currentQuestion);
    _recordQuestionTime();
    _currentQuestionIndex.value = index;
    _event(
      'QUESTION_VIEWED',
      payload: {'reason': 'navigation', 'position': index},
    );
    unawaited(saveProgress());
    final nextAudio = _questionAudio(currentQuestion);
    if (nextAudio == null) {
      unawaited(stopAudio());
    } else if (nextAudio != previousAudio ||
        _currentAudioUrl.value != nextAudio) {
      // A new source stops the old recording; shared conversations keep playing.
      unawaited(playAudio(nextAudio));
    }
  }

  Future<void> submitTest() async {
    if (!_sameContext) return;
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
        if (!_sameContext) return;
        await _apiClient.put('/tests/attempts/$attemptId/complete', {});
        _submissionCompleted = true;
        unawaited(_events.flush());
        await _storage.remove(_draftKey);
        await _forgetAttempt();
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
    await _forgetAttempt();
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
    await _forgetAttempt();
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
