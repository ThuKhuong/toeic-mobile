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
  final ApiClient _apiClient = ApiClient();
  final AudioPlayer _audioPlayer = AudioPlayer();
  final FlutterTts _flutterTts = FlutterTts();

  // Observable states
  final _isLoading = false.obs;
  final _vocabularies = <Map<String, dynamic>>[].obs;
  final _groupedVocabularies = <String, List<Map<String, dynamic>>>{}.obs;
  final _categories = <String>[].obs;
  final _selectedCategory = 'all'.obs;
  final _isPlaying = false.obs;
  final _categoryLabels = <String, String>{}.obs;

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
      return _vocabularies;
    }
    return _groupedVocabularies[_selectedCategory.value] ?? [];
  }

  @override
  void onInit() {
    super.onInit();
    _initializeAudio();
    _initializeTts();
    loadVocabularies();
  }

  Future<void> _initializeAudio() async {
    try {
      // Set audio session for media playback
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());

      // Set initial volume
      await _audioPlayer.setVolume(1.0);
    } catch (e) { /* Audio is optional; continue with the available fallback. */ }
  }

  @override
  void onClose() {
    _audioPlayer.dispose();
    _flutterTts.stop();
    super.onClose();
  }

  void _initializeTts() async {
    await _flutterTts.setLanguage('en-US');
    await _flutterTts.setSpeechRate(0.6);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);
  }

  Future<void> loadVocabularies() async {
    try {
      _isLoading.value = true;
      final response = await _apiClient.get('/student/vocabulary');

      if (response is Map) {
        // New format with success field
        if (response['success'] == true) {
          // Load flat array
          if (response['data'] is List) {
            _vocabularies.assignAll(
              response['data'].cast<Map<String, dynamic>>(),
            );
          }

          // Load grouped data
          if (response['grouped'] is Map) {
            final grouped = response['grouped'] as Map<String, dynamic>;
            _groupedVocabularies.assignAll(
              grouped.map(
                (key, value) =>
                    MapEntry(key, (value as List).cast<Map<String, dynamic>>()),
              ),
            );
          }

          // Load categories
          if (response['categories'] is List) {
            final cats = (response['categories'] as List).cast<String>();
            _categories.assignAll(['all', ...cats]);
          }
        }
        // Legacy format fallback
        else if (response['data'] is List) {
          _vocabularies.assignAll(
            response['data'].cast<Map<String, dynamic>>(),
          );
          // Set default categories for legacy format
          _categories.assignAll([
            'all',
            'business',
            'travel',
            'technology',
            'daily_life',
            'finance',
            'health',
          ]);
        }
      } else if (response is List) {
        // Direct array response
        _vocabularies.assignAll(response.cast<Map<String, dynamic>>());
        _categories.assignAll(['all']);
      }

      // Enrich categories/labels using topics API
      try {
        final catsRes = await _apiClient.get(
          '/student/vocabulary/categories/list',
        );
        if (catsRes is List) {
          final List<Map<String, dynamic>> catRows = catsRes
              .cast<Map<String, dynamic>>();
          final Map<int, String> idToName = {
            for (final r in catRows)
              (r['topic_id'] as int): (r['topic_name'] as String),
          };
          String slug(String s) =>
              s.toLowerCase().replaceAll(RegExp(r"\s+"), '_');

          final Set<String> slugsInData = {};
          final Set<String> topicSlugs = {
            for (final name in idToName.values) slug(name),
          };

          _groupedVocabularies.clear();
          bool hasOthers = false;

          for (final v in _vocabularies) {
            final name = idToName[v['topic_id']] ?? (v['category'] ?? 'Others');
            final key = slug(name);
            if (!idToName.containsKey(v['topic_id'])) hasOthers = true;
            slugsInData.add(key);
            _categoryLabels[key] = name;
            final list = _groupedVocabularies[key] ?? <Map<String, dynamic>>[];
            list.add({...v, 'category': key});
            _groupedVocabularies[key] = list;
          }

          final List<String> finalCats = ['all', ...topicSlugs];
          if (hasOthers) finalCats.add('others');
          _categories.assignAll(finalCats);
        }
      } catch (_) {}
    } catch (e) {
      studyMessage(
        'Error',
        'Không thể tải từ vựng: $e',
        snackPosition: SnackPosition.TOP,
      );
    } finally {
      _isLoading.value = false;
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
          await _playAudioFromUrl(audioUrl);
          return;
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
        'https://api.dictionaryapi.dev/api/v2/entries/en/$word',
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
    } catch (e) { /* Audio is optional; continue with the available fallback. */ }
    return null;
  }

  Future<void> _playAudioFromUrl(String audioUrl) async {
    try {
      // Stop any current playback
      await _audioPlayer.stop();

      // Set the URL and wait for it to be ready
      final duration = await _audioPlayer.setUrl(audioUrl);

      if (duration == null) {
        throw Exception('Failed to load audio file from URL');
      }

      // Set volume to maximum
      await _audioPlayer.setVolume(1.0);

      // Play the audio
      await _audioPlayer.play();

      // Wait for audio to finish or timeout after 10 seconds
      await _audioPlayer.playerStateStream
          .timeout(const Duration(seconds: 10))
          .firstWhere(
            (state) => state.processingState == ProcessingState.completed,
          );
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

