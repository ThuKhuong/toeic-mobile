import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/vocabulary_controller.dart';
import '../ui/toeic_theme.dart';
import '../ui/toeic_widgets.dart';
import 'vocabulary_study_screen.dart';
import 'vocabulary_word_editor_screen.dart';
import 'vocabulary_topic_screen.dart';

class VocabularyScreen extends StatefulWidget {
  const VocabularyScreen({super.key});
  @override
  State<VocabularyScreen> createState() => _VocabularyScreenState();
}

class _VocabularyScreenState extends State<VocabularyScreen> {
  final c = Get.find<VocabularyController>();
  String query = '';
  void editWord([Map<String, dynamic>? word]) =>
      Get.to(() => VocabularyWordEditorScreen(controller: c, word: word));

  Future<void> deleteWord(Map<String, dynamic> word) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Xóa “${word['word']}”?'),
        content: const Text(
          'Từ và tiến độ học của từ này sẽ được xóa khỏi sổ cá nhân.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Xóa từ'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final message = await c.deleteWord(word);
    if (mounted && message != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) => StudyScaffold(
    appBar: AppBar(title: const Text('Sổ từ của tôi')),
    bottomNavigationBar: const StudyNavigation(selected: 2),
    body: Obx(
      () => RefreshIndicator(
        onRefresh: c.refreshVocabularies,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: StudyPage(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: ToeicColors.teal,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: c.editing.value
                                ? null
                                : () => editWord(),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Thêm từ'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: ToeicColors.ink,
                              minimumSize: const Size(0, 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              side: const BorderSide(color: Color(0xFFCBD5E1)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: () => Get.to(
                              () => VocabularyTopicScreen(controller: c),
                            ),
                            icon: const Icon(
                              Icons.folder_outlined,
                              size: 17,
                              color: ToeicColors.teal,
                            ),
                            label: const Text(
                              'Chủ đề của tôi',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: ToeicColors.ink,
                              disabledBackgroundColor: const Color(0xFFF8FAFC),
                              minimumSize: const Size(0, 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              side: const BorderSide(color: Color(0xFFCBD5E1)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed:
                                c.isLoading ||
                                    c.learningError.isNotEmpty ||
                                    c.filteredVocabularies.isEmpty
                                ? null
                                : () async {
                                    await Get.to(
                                      () => VocabularyStudyScreen(
                                        options: c.studyOptions,
                                      ),
                                    );
                                    await c.loadProgress();
                                  },
                            icon: const Icon(
                              Icons.style_outlined,
                              size: 17,
                              color: ToeicColors.teal,
                            ),
                            label: const Text(
                              'Học flashcard',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: ToeicColors.ink,
                              disabledBackgroundColor: const Color(0xFFF8FAFC),
                              minimumSize: const Size(0, 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              side: const BorderSide(color: Color(0xFFCBD5E1)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed:
                                c.isLoading ||
                                    c.learningError.isNotEmpty ||
                                    c.filteredVocabularies.isEmpty
                                ? null
                                : () async {
                                    await Get.toNamed(
                                      '/vocab-quiz',
                                      arguments: c.studyOptions,
                                    );
                                    await c.loadProgress();
                                  },
                            icon: const Icon(
                              Icons.quiz_outlined,
                              size: 17,
                              color: ToeicColors.teal,
                            ),
                            label: const Text(
                              'Làm quiz',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (c.libraryError.isNotEmpty)
                  Card(
                    child: ListTile(
                      title: Text(c.libraryError.value),
                      trailing: TextButton(
                        onPressed: c.refreshVocabularies,
                        child: const Text('Thử lại'),
                      ),
                    ),
                  ),
                if (c.learningError.isNotEmpty)
                  Card(
                    child: ListTile(
                      title: Text(c.learningError.value),
                      trailing: TextButton(
                        onPressed: c.loadProgress,
                        child: const Text('Thử lại'),
                      ),
                    ),
                  )
                else
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.getCategoryDisplayName(c.selectedCategory),
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Đã học ${c.learnedCount}/${c.categoryWords.length} từ · Đã nhớ ${c.knownCount} từ',
                            style: const TextStyle(
                              fontSize: 12,
                              color: ToeicColors.muted,
                            ),
                          ),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(
                            minHeight: 4,
                            value: c.categoryWords.isEmpty
                                ? 0
                                : c.learnedCount / c.categoryWords.length,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${c.savedCount} từ đã đánh dấu · ${c.reviewCount} từ cần ôn',
                            style: const TextStyle(
                              fontSize: 12,
                              color: ToeicColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final item in const [
                      ('all', 'Tất cả'),
                      ('saved', 'Đánh dấu'),
                      ('review', 'Cần ôn'),
                    ])
                      ChoiceChip(
                        label: Text(item.$2),
                        selected: c.selectedScope.value == item.$1,
                        onSelected: c.learningError.isNotEmpty
                            ? null
                            : (_) => c.selectedScope.value = item.$1,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  onChanged: (v) =>
                      setState(() => query = v.trim().toLowerCase()),
                  decoration: const InputDecoration(
                    hintText: 'Tìm từ hoặc nghĩa tiếng Việt',
                    prefixIcon: Icon(Icons.search, size: 18),
                  ),
                ),
                const SizedBox(height: 16),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: c.categories
                        .map(
                          (category) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(c.getCategoryDisplayName(category)),
                              selected: c.selectedCategory == category,
                              onSelected: (_) => c.selectCategory(category),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
                const SizedBox(height: 20),
                if (c.isLoading)
                  const Center(child: CircularProgressIndicator())
                else if (words.isEmpty)
                  StudyEmpty(
                    title: 'Chưa tìm thấy từ',
                    message: c.selectedScope.value == 'saved'
                        ? 'Đánh dấu các từ bạn muốn ưu tiên học trong sổ cá nhân.'
                        : c.selectedScope.value == 'review'
                        ? 'Các từ chọn “Cần ôn” và từ trả lời sai trong quiz sẽ xuất hiện ở đây.'
                        : 'Bấm “Thêm từ” để nhập từ tiếng Anh và nghĩa bạn muốn học.',
                    icon: Icons.menu_book_outlined,
                    onRetry: c.libraryError.isNotEmpty
                        ? c.refreshVocabularies
                        : null,
                  )
                else
                  ...words.map(
                    (w) => Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${w['word'] ?? ''}',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.headlineSmall,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: c.isSaved(w)
                                        ? 'Bỏ đánh dấu'
                                        : 'Đánh dấu từ',
                                    onPressed:
                                        c.savingIds.contains(c.wordId(w)) ||
                                            c.learningError.isNotEmpty
                                        ? null
                                        : () => c.toggleSaved(w),
                                    icon: Icon(
                                      c.isSaved(w)
                                          ? Icons.bookmark
                                          : Icons.bookmark_border,
                                    ),
                                  ),
                                  IconButton.filledTonal(
                                    tooltip: 'Nghe phát âm',
                                    style: IconButton.styleFrom(
                                      backgroundColor: const Color(0xFFE0F7F3),
                                      foregroundColor: ToeicColors.teal,
                                    ),
                                    onPressed: c.isPlaying
                                        ? null
                                        : () => c.playPronunciation(
                                            '${w['word']}',
                                          ),
                                    icon: const Icon(
                                      Icons.volume_up_outlined,
                                      color: ToeicColors.teal,
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    tooltip: 'Tùy chọn từ',
                                    enabled: !c.editing.value,
                                    onSelected: (action) => action == 'edit'
                                        ? editWord(w)
                                        : deleteWord(w),
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(
                                        value: 'edit',
                                        child: Text('Sửa từ'),
                                      ),
                                      PopupMenuItem(
                                        value: 'delete',
                                        child: Text('Xóa từ'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              if (w['pronunciation'] != null)
                                Text(
                                  '${w['pronunciation']}',
                                  style: const TextStyle(
                                    color: ToeicColors.muted,
                                  ),
                                ),
                              const SizedBox(height: 12),
                              if (c.learningError.isEmpty) ...[
                                StudyTag(c.statusLabel(w)),
                                const SizedBox(height: 8),
                              ],
                              if (w['part_of_speech'] != null)
                                StudyTag('${w['part_of_speech']}'),
                              const SizedBox(height: 8),
                              Text(
                                '${w['meaning_vi'] ?? w['meaning_en'] ?? ''}',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              if (w['example_sentence'] != null) ...[
                                const Divider(height: 28),
                                Text(
                                  '${w['example_sentence']}',
                                  style: const TextStyle(
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                                if (w['example_translation'] != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      '${w['example_translation']}',
                                      style: const TextStyle(
                                        color: ToeicColors.muted,
                                      ),
                                    ),
                                  ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  List<Map<String, dynamic>> get words => c.filteredVocabularies
      .where(
        (w) => '${w['word']} ${w['meaning_vi']}'.toLowerCase().contains(query),
      )
      .toList();
}
