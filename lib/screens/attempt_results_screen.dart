import 'package:flutter/material.dart';
import '../ui/result_page.dart';
import '../ui/toeic_widgets.dart';

class AttemptResultsScreen extends StatelessWidget {
  final Map<String, dynamic> result;
  const AttemptResultsScreen({super.key, required this.result});
  @override
  Widget build(BuildContext context) {
    final attempt = Map<String, dynamic>.from(result['attempt'] ?? {});
    return ResultPage(
      title: attempt['test_name']?.toString() ?? 'Bài luyện TOEIC',
      correct: studyInt(attempt['total_correct']),
      total: studyInt(attempt['total_questions']),
      minutes: studyInt(attempt['time_spent']),
      answers: (result['answers'] as List? ?? [])
          .map((a) => Map<String, dynamic>.from(a))
          .toList(),
    );
  }
}
