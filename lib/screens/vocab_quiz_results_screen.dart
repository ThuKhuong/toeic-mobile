import 'package:flutter/material.dart';
import '../controllers/vocab_quiz_controller.dart';
import '../ui/result_page.dart';

class VocabQuizResultsScreen extends StatelessWidget {
  final VocabQuizController controller;
  const VocabQuizResultsScreen({super.key, required this.controller});
  @override
  Widget build(BuildContext context) {
    final details = controller.buildAnswerDetails();
    return ResultPage(
      title: 'Ôn tập từ vựng',
      correct: details.where((a) => a['is_correct'] == true).length,
      total: details.length,
      minutes: controller.lastDurationMinutes,
      notice:
          'Kết quả ôn từ vựng của lần này. Không tính vào lịch sử luyện đề.',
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
