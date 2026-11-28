import '../ui/study_message.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:audio_session/audio_session.dart';
import '../core/api_client.dart';

class VocabularyController extends GetxController {
  final ApiClient _apiClient;
  final bool enableAudio;
  VocabularyController({ApiClient? apiClient, this.enableAudio = true})
    : _apiClient = apiClient ?? ApiClient();
  AudioPlayer? _playerInstance;
  FlutterTts? _ttsInstance;
  AudioPlayer get _audioPlayer => _playerInstance ??= AudioPlayer();
  FlutterTts get _flutterTts => _ttsInstance ??= FlutterTts();

  // Observable states
  final _isLoading = false.obs;
  final _vocabularies = <Map<String, dynamic>>[].obs;
  final _groupedVocabularies = <String, List<Map<String, dynamic>>>{}.obs;
  final _categories = <String>[].obs;
  final _selectedCategory = 'all'.obs;
  final _isPlaying = false.obs;
  final _categoryLabels = <String, String>{}.obs;
  final progress = <int, Map<String, dynamic>>{}.obs;
  final savingIds = <int>{}.obs;
  final learningError = ''.obs;
  final libraryError = ''.obs;
  final editing = false.obs;
  final selectedScope = 'all'.obs;
  final topics = <Map<String, dynamic>>[].obs;

  // Getters
  bool get isLoading => _isLoading.value;
  bool get isPlaying => _isPlaying.value;
  List<Map<String, dynamic>> get vocabularies => _vocabularies;
  Map<String, List<Map<String, dynamic>>> get groupedVocabularies =>
      _groupedVocabularies;
  List<String> get categories => _categories;
  String get selectedCategory => _selectedCategory.value;
  Map<String, String> get categoryLabels => _categoryLabels;

  // Filtered vocabularies based on selected category
  List<Map<String, dynamic>> get filteredVocabularies {
    if (_selectedCategory.value == 'all') {
      return _vocabularies.where(matchesScope).toList();
    }
    return (_groupedVocabularies[_selectedCategory.value] ?? [])
        .where(matchesScope)
        .toList();
  }

  int wordId(Map<String, dynamic> word) => int.parse('${word['vocab_id']}');
  bool isSaved(Map<String, dynamic> word) =>
      progress[wordId(word)]?['saved'] == true;
  bool needsReview(Map<String, dynamic> word) =>
      progress[wordId(word)]?['needs_review'] == true;
  bool matchesScope(Map<String, dynamic> word) => switch (selectedScope.value) {
    'saved' => isSaved(word),
    'review' => needsReview(word),
    _ => true,
  };
  List<Map<String, dynamic>> get categoryWords =>
      _selectedCategory.value == 'all'
      ? _vocabularies.toList()
      : (_groupedVocabularies[_selectedCategory.value] ?? []);
  int get learnedCount => categoryWords
      .where((w) => progress[wordId(w)]?['learned_at'] != null)
      .length;
  int get knownCount => categoryWords
      .where((w) => progress[wordId(w)]?['status'] == 'known')
      .length;
  int get reviewCount => categoryWords.where(needsReview).length;
  int get savedCount => categoryWords.where(isSaved).length;
  int? get selectedTopicId => selectedCategory.startsWith('topic_')
      ? int.tryParse(selectedCategory.substring(6))
      : null;

  Map<String, dynamic> get studyOptions => {
    'scope': selectedScope.value,
    if (selectedTopicId != null) 'topic_id': selectedTopicId,
    if (selectedCategory == 'others') 'unassigned': true,
  };

  String statusLabel(Map<String, dynamic> word) {
    final p = progress[wordId(word)];
    if (p?['needs_review'] == true) return 'Cần ôn';
    if (p?['status'] == 'known') return 'Đã nhớ';
    if (p?['learned_at'] != null) return 'Đang học';
    return 'Chưa học';
  }

  Future<void> loadProgress() async {
    try {
      final rows = await _apiClient.get('/student/vocabulary/learning') as List;
      progress.assignAll({
        for (final raw in rows)
          int.parse('${raw['vocab_id']}'): Map<String, dynamic>.from(raw),
      });
      learningError.value = '';
    } catch (_) {
      learningError.value = 'Chưa tải được sổ từ và tiến độ. Vui lòng thử lại.';
    }
  }

  Future<void> toggleSaved(Map<String, dynamic> word) async {
    final id = wordId(word);
    if (savingIds.contains(id) || learningError.isNotEmpty) return;
    savingIds.add(id);
    try {
      final row = await _apiClient.put('/student/vocabulary/$id/saved', {
        'saved': !isSaved(word),
      });
      progress[id] = Map<String, dynamic>.from(row);
    } catch (_) {
      studyMessage('Chưa lưu được', 'Vui lòng kiểm tra kết nối rồi thử lại.');
    } finally {
      savingIds.remove(id);
    }
  }

  @override
  void onInit() {
    super.onInit();
    if (enableAudio) {
      _initializeAudio();
      _initializeTts();
    }
    loadVocabularies();
  }

  Future<void> _initializeAudio() async {
    try {
      // Set audio session for media playback
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());

      // Set initial volume
      await _audioPlayer.setVolume(1.0);
    } catch (e) {
      /* Audio is optional; continue with the available fallback. */
    }
  }

  @override
  void onClose() {
    _playerInstance?.dispose();
    _ttsInstance?.stop();
    super.onClose();
  }

  void _initializeTts() async {
    try {
      await _flutterTts.setLanguage('en-US');
      await _flutterTts.setSpeechRate(0.6);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);
    } catch (_) {
      // Initialization is optional; retry when pronunciation is requested.
    }
  }

  Future<void> loadVocabularies() async {
    _isLoading.value = true;
    libraryError.value = '';
    try {
      final data = await Future.wait([
        _apiClient.get('/student/vocabulary'),
        _apiClient.get('/student/vocabulary/categories/list'),
      ]);
      final response = data[0];
      final rows = response is Map
          ? response['data'] as List
          : response as List;
      _vocabularies.assignAll(
        rows.map((row) => Map<String, dynamic>.from(row)),
      );
      topics.assignAll(
        (data[1] as List).map((row) => Map<String, dynamic>.from(row)),
      );
      _categoryLabels.assignAll({
        'all': 'Tất cả từ vựng',
        'others': 'Chưa phân loại',
      });
      _groupedVocabularies.clear();
      final topicIds = {
        for (final topic in topics) int.parse('${topic['topic_id']}'),
      };
      for (final topic in topics) {
        _categoryLabels['topic_${topic['topic_id']}'] =
            '${topic['topic_name']}';
      }
      for (final word in _vocabularies) {
        final topicId = int.tryParse('${word['topic_id']}');
        final key = topicIds.contains(topicId) ? 'topic_$topicId' : 'others';
        _groupedVocabularies.putIfAbsent(key, () => []).add(word);
      }
      _categories.assignAll([
        'all',
        ...topics.map((topic) => 'topic_${topic['topic_id']}'),
        if (_groupedVocabularies.containsKey('others')) 'others',
      ]);
      if (!_categories.contains(selectedCategory)) {
        _selectedCategory.value = 'all';
      }
      await loadProgress();
    } catch (_) {
      libraryError.value =
          'Chưa tải được sổ từ. Vui lòng kiểm tra kết nối rồi thử lại.';
    } finally {
      _isLoading.value = false;
    }
  }

  bool hasWordInNotebook(String wordText) {
    final normalized = wordText.trim().toLowerCase();
    if (normalized.isEmpty) return false;
    return _vocabularies.any(
      (item) => (item['word']?.toString().trim().toLowerCase() ?? '') == normalized,
    );
  }

  Future<List<Map<String, dynamic>>> searchDictionary([String query = '']) async {
    try {
      final response = await _apiClient.get(
        '/student/vocabulary/dictionary',
        queryParameters: query.trim().isEmpty ? null : {'q': query.trim()},
      );
      final rows = response is Map
          ? (response['data'] as List? ?? const [])
          : (response is List ? response : const []);
      return rows.map((row) => Map<String, dynamic>.from(row)).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<String?> saveWord(Map<String, dynamic> data, {int? vocabId}) async {
    if (editing.value) return 'Đang lưu thay đổi, vui lòng chờ.';
    editing.value = true;
    try {
      if (vocabId == null) {
        await _apiClient.post('/student/vocabulary', data);
      } else {
        await _apiClient.put('/student/vocabulary/$vocabId', data);
      }
      await loadVocabularies();
      return null;
    } on ApiException catch (e) {
      return e.statusCode == 404
          ? 'Từ hoặc chủ đề không còn tồn tại. Hãy tải lại sổ từ.'
          : 'Chưa lưu được từ. Vui lòng kiểm tra kết nối rồi thử lại.';
    } catch (_) {
      return 'Chưa lưu được từ. Vui lòng thử lại.';
    } finally {
      editing.value = false;
    }
  }

  Future<String?> deleteWord(Map<String, dynamic> word) async {
    if (editing.value) return 'Đang lưu thay đổi, vui lòng chờ.';
    editing.value = true;
    try {
      await _apiClient.delete('/student/vocabulary/${wordId(word)}');
      await loadVocabularies();
      return null;
    } catch (_) {
      return 'Chưa xóa được từ. Vui lòng tải lại rồi thử lại.';
    } finally {
      editing.value = false;
    }
  }

  Future<String?> saveTopic(String name, {int? topicId}) async {
    if (editing.value) return 'Đang lưu thay đổi, vui lòng chờ.';
    editing.value = true;
    try {
      if (topicId == null) {
        await _apiClient.post('/student/vocabulary/topics', {
          'name': name.trim(),
        });
      } else {
        await _apiClient.put('/student/vocabulary/topics/$topicId', {
          'name': name.trim(),
        });
      }
      await loadVocabularies();
      return null;
    } on ApiException catch (e) {
      return e.statusCode == 409
          ? 'Bạn đã có chủ đề với tên này.'
          : 'Chưa lưu được chủ đề. Vui lòng thử lại.';
    } catch (_) {
      return 'Chưa lưu được chủ đề. Vui lòng thử lại.';
    } finally {
      editing.value = false;
    }
  }

  Future<String?> deleteTopic(int topicId) async {
    if (editing.value) return 'Đang lưu thay đổi, vui lòng chờ.';
    editing.value = true;
    try {
      await _apiClient.delete('/student/vocabulary/topics/$topicId');
      await loadVocabularies();
      return null;
    } catch (_) {
      return 'Chưa xóa được chủ đề. Vui lòng thử lại.';
    } finally {
      editing.value = false;
    }
  }

  void selectCategory(String category) {
    _selectedCategory.value = category;
  }

  String getCategoryDisplayName(String category) {
    if (category == 'all') return 'Tất cả từ vựng';
    final label = _categoryLabels[category];
    if (label != null && label.isNotEmpty) return label;
    switch (category) {
      case 'business':
        return 'Kinh doanh (Business)';
      case 'travel':
        return 'Du lịch (Travel)';
      case 'technology':
        return 'Công nghệ (Technology)';
      case 'daily_life':
        return 'Đời sống (Daily Life)';
      case 'finance':
        return 'Tài chính (Finance)';
      case 'health':
        return 'Sức khỏe (Health)';
      default:
        return category.replaceAll('_', ' ').toUpperCase();
    }
  }

  Future<void> refreshVocabularies() async {
    await loadVocabularies();
  }

  Future<void> playPronunciation(String word) async {
    word = word.trim();
    if (word.isEmpty) return;
    if (_isPlaying.value) {
      return;
    }

    try {
      _isPlaying.value = true;

      // Check internet connectivity
      final connectivityResult = await Connectivity().checkConnectivity();
      final hasInternet = !connectivityResult.contains(ConnectivityResult.none);

      if (hasInternet) {
        // Try to get pronunciation from dictionary API
        final audioUrl = await _getAudioFromDictionaryAPI(word);
        if (audioUrl != null) {
          try {
            await _playAudioFromUrl(audioUrl);
            return;
          } catch (_) {
            await _audioPlayer.stop();
            // An audio URL can exist but be unavailable. Still try device TTS.
          }
        } else {}
      } else {}

      // Fallback to TTS
      await _playWithTTS(word);
    } catch (e) {
      studyMessage(
        'Lỗi phát âm',
        'Không thể phát âm từ "$word": ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 3),
        backgroundColor: Colors.orange[100],
        colorText: Colors.orange[800],
      );
    } finally {
      _isPlaying.value = false;
    }
  }

  Future<String?> _getAudioFromDictionaryAPI(String word) async {
    try {
      final dio = Dio();
      dio.options.connectTimeout = const Duration(seconds: 5);
      dio.options.receiveTimeout = const Duration(seconds: 10);

      final response = await dio.get(
        'https://api.dictionaryapi.dev/api/v2/entries/en/${Uri.encodeComponent(word)}',
      );

      if (response.statusCode == 200 && response.data is List) {
        final List data = response.data;
        for (final entry in data) {
          if (entry['phonetics'] != null) {
            for (final phonetic in entry['phonetics']) {
              if (phonetic['audio'] != null && phonetic['audio'].isNotEmpty) {
                final audioUrl = phonetic['audio'] as String;
                return audioUrl;
              }
            }
          }
        }
      } else {}
    } catch (e) {
      /* Audio is optional; continue with the available fallback. */
    }
    return null;
  }

  Future<void> _playAudioFromUrl(String audioUrl) async {
    try {
      // Stop any current playback
      await _audioPlayer.stop();

      // Set the URL and wait for it to be ready
      await _audioPlayer.setUrl(audioUrl).timeout(const Duration(seconds: 10));

      // Set volume to maximum
      await _audioPlayer.setVolume(1.0);

      // Play the audio
      // just_audio's play future completes at the end of playback. Bound the
      // actual playback, rather than waiting again after that future finishes.
      await _audioPlayer.play().timeout(const Duration(seconds: 10));
    } catch (e) {
      throw Exception('Audio playback failed: $e');
    }
  }

  Future<void> _playWithTTS(String word) async {
    try {
      // Configure TTS settings
      await _flutterTts.setLanguage("en-US");
      await _flutterTts.setSpeechRate(0.5); // Slower speech rate for learning
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);

      // Speak the word
      await _flutterTts.speak(word);
    } catch (e) {
      throw Exception('TTS failed: $e');
    }
  }
}
