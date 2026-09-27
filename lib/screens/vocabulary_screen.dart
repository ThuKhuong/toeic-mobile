import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/vocabulary_controller.dart';
import '../ui/toeic_theme.dart';
import '../ui/toeic_widgets.dart';

class VocabularyScreen extends StatefulWidget {
  const VocabularyScreen({super.key});
  @override
  State<VocabularyScreen> createState() => _VocabularyScreenState();
}

class _VocabularyScreenState extends State<VocabularyScreen> {
  final c = Get.find<VocabularyController>();
  String query = '';
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Từ vựng TOEIC')),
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
                const StudyHeading(

                  title: 'Tích lũy từng từ.',
                  subtitle:
                      'Từ vựng theo ngữ cảnh công việc và giao tiếp thường gặp trong TOEIC.',
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () => Get.toNamed('/vocab-quiz'),
                  icon: const Icon(Icons.style_outlined),
                  label: const Text('Ôn tập bằng quiz'),
                ),
                const SizedBox(height: 20),
                TextField(
                  onChanged: (v) =>
                      setState(() => query = v.trim().toLowerCase()),
                  decoration: const InputDecoration(
                    hintText: 'Tìm từ hoặc nghĩa tiếng Việt',
                    prefixIcon: Icon(Icons.search),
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
                    message: 'Thử từ khóa khác hoặc tải lại thư viện.',
                    icon: Icons.menu_book_outlined,
                    onRetry: c.refreshVocabularies,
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
                                  IconButton.filledTonal(
                                    tooltip: 'Nghe phát âm',
                                    onPressed: c.isPlaying
                                        ? null
                                        : () => c.playPronunciation(
                                            '${w['word']}',
                                          ),
                                    icon: const Icon(Icons.volume_up_outlined),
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
