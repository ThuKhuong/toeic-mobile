import 'package:flutter/material.dart';
import 'toeic_theme.dart';
import 'toeic_widgets.dart';

class AttemptFeedbackCard extends StatelessWidget {
  final Map<String, dynamic> feedback;
  final ValueChanged<int>? onPractice;
  const AttemptFeedbackCard({
    super.key,
    required this.feedback,
    this.onPractice,
  });

  @override
  Widget build(BuildContext context) {
    final parts = feedback['parts'] as List? ?? [];
    final recommendations = feedback['recommendations'] as List? ?? [];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Nhận xét & hướng luyện tập',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            const Text(
              'Dựa trên bài vừa nộp · Nhận xét theo số liệu',
              style: TextStyle(fontSize: 12, color: ToeicColors.muted),
            ),
            const SizedBox(height: 12),
            Text(
              feedback['summary']?.toString() ?? '',
              style: const TextStyle(height: 1.7),
            ),
            for (final part in parts)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      part['message']?.toString() ?? '',
                      style: const TextStyle(height: 1.6),
                    ),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(
                      value: studyInt(part['total']) > 0
                          ? studyInt(part['correct']) / studyInt(part['total'])
                          : 0,
                      color: ToeicColors.teal,
                      backgroundColor: ToeicColors.mint,
                      minHeight: 5,
                    ),
                  ],
                ),
              ),
            if (recommendations.isNotEmpty) ...[
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final recommendation in recommendations)
                    if (studyInt(recommendation['part']) >= 1 &&
                        studyInt(recommendation['part']) <= 7)
                      OutlinedButton.icon(
                        onPressed: onPractice == null
                            ? null
                            : () =>
                                  onPractice!(studyInt(recommendation['part'])),
                        icon: const Icon(Icons.play_arrow_rounded, size: 18),
                        label: Text(
                          recommendation['label']?.toString() ?? 'Luyện tiếp',
                        ),
                      ),
                ],
              ),
            ],
            if ((feedback['limitation']?.toString() ?? '').isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                feedback['limitation'].toString(),
                style: const TextStyle(
                  color: ToeicColors.muted,
                  fontSize: 12,
                  height: 1.6,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
