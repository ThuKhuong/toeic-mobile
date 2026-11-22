import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/vocab_quiz_controller.dart';
import '../controllers/vocabulary_controller.dart';
import '../ui/result_page.dart';
import 'vocabulary_study_screen.dart';

class VocabQuizResultsScreen extends StatelessWidget {
  final VocabQuizController controller;
  const VocabQuizResultsScreen({super.key, required this.controller});
  @override
  Widget build(BuildContext context) {
    final details = controller.buildAnswerDetails();
    final wrongIds = details
        .where((a) => a['is_correct'] != true)
        .map((a) => a['vocab_id'])
        .toList();
    return ResultPage(
      title: 'Ôn tập từ vựng',
      correct: details.where((a) => a['is_correct'] == true).length,
      total: details.length,
      minutes: controller.lastDurationMinutes,
      notice:
          'Đã lưu tiến độ từ vựng. Các từ sai hoặc bỏ trống được đưa vào mục “Cần ôn”.',
      actions: [
        Obx(
          () => controller.error.isEmpty
              ? const SizedBox.shrink()
              : Text(controller.error.value),
        ),
        if (wrongIds.isNotEmpty) ...[
          FilledButton.icon(
            onPressed: () async {
              await Get.to(
                () => VocabularyStudyScreen(
                  title: 'Ôn từ sai và bỏ trống',
                  options: {'scope': 'all', 'vocab_ids': wrongIds},
                ),
              );
              if (Get.isRegistered<VocabularyController>()) {
                await Get.find<VocabularyController>().loadProgress();
              }
            },
            icon: const Icon(Icons.style_outlined),
            label: const Text('Ôn từ sai và bỏ trống'),
          ),
          Obx(
            () => OutlinedButton(
              onPressed: controller.isLoading
                  ? null
                  : () async {
                      final started = await controller.startQuizWithOptions({
                        'scope': 'all',
                        'vocab_ids': wrongIds,
                      });
                      if (started) Get.back();
                    },
              child: Text(
                controller.isLoading ? 'Đang tạo quiz…' : 'Quiz lại các từ này',
              ),
            ),
          ),
        ],
        TextButton(
          onPressed: () => Get.offAllNamed('/vocabulary'),
          child: const Text('Về thư viện'),
        ),
      ],
      answers: details
          .map(
            (a) => <String, dynamic>{
              ...a,
              'question_text': a['word'],
              'user_answer': a['selected_label'],
              'correct_answer': a['correct_label'],
            },
          )
          .toList(),
    );
  }
}
