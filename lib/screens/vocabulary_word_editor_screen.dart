import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/vocabulary_controller.dart';
import '../ui/toeic_widgets.dart';
import 'vocabulary_topic_screen.dart';

class VocabularyWordEditorScreen extends StatefulWidget {
  final VocabularyController controller;
  final Map<String, dynamic>? word;
  const VocabularyWordEditorScreen({
    super.key,
    required this.controller,
    this.word,
  });
  @override
  State<VocabularyWordEditorScreen> createState() =>
      _VocabularyWordEditorScreenState();
}

class _VocabularyWordEditorScreenState
    extends State<VocabularyWordEditorScreen> {
  final form = GlobalKey<FormState>();
  late final fields = {
    for (final key in [
      'word',
      'meaning_vi',
      'pronunciation',
      'part_of_speech',
      'example_sentence',
      'example_translation',
    ])
      key: TextEditingController(text: widget.word?[key]?.toString() ?? ''),
  };
  late int? topicId =
      int.tryParse('${widget.word?['topic_id']}') ??
      widget.controller.selectedTopicId;
  String? error;
  bool saving = false;

  @override
  void dispose() {
    for (final field in fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    setState(() {
      saving = true;
      error = null;
    });
    final message = await widget.controller.saveWord(
      {
        for (final entry in fields.entries) entry.key: entry.value.text.trim(),
        'topic_id': topicId,
        if (widget.word?['meaning_en'] != null)
          'meaning_en': widget.word!['meaning_en'],
      },
      vocabId: widget.word == null
          ? null
          : widget.controller.wordId(widget.word!),
    );
    if (!mounted) return;
    if (message == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        saving = false;
        error = message;
      });
    }
  }

  Widget field(
    String key,
    String label, {
    bool required = false,
    int maxLength = 255,
    int lines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      controller: fields[key],
      enabled: !saving,
      maxLength: maxLength,
      maxLines: lines,
      decoration: InputDecoration(labelText: label),
      validator: (value) => required && (value == null || value.trim().isEmpty)
          ? 'Vui lòng nhập $label.'
          : null,
    ),
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: Scaffold(
      appBar: AppBar(
        title: Text(widget.word == null ? 'Thêm từ mới' : 'Sửa từ vựng'),
      ),
      body: SingleChildScrollView(
        child: StudyPage(
          child: Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Từ và nghĩa được lưu riêng trong tài khoản của bạn.',
                ),
                const SizedBox(height: 20),
                field('word', 'Từ tiếng Anh', required: true),
                field(
                  'meaning_vi',
                  'Nghĩa tiếng Việt',
                  required: true,
                  maxLength: 3000,
                  lines: 3,
                ),
                Obx(
                  () => DropdownButtonFormField<int>(
                    key: ValueKey(
                      '${widget.controller.topics.length}:$topicId',
                    ),
                    initialValue:
                        widget.controller.topics.any(
                          (topic) =>
                              int.parse('${topic['topic_id']}') == topicId,
                        )
                        ? topicId
                        : null,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Chủ đề'),
                    items: [
                      const DropdownMenuItem<int>(
                        value: null,
                        child: Text('Chưa phân loại'),
                      ),
                      for (final topic in widget.controller.topics)
                        DropdownMenuItem(
                          value: int.parse('${topic['topic_id']}'),
                          child: Text(
                            '${topic['topic_name']}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: saving
                        ? null
                        : (value) => setState(() => topicId = value),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: saving
                        ? null
                        : () async {
                            await editVocabularyTopic(
                              context,
                              widget.controller,
                            );
                          },
                    icon: const Icon(Icons.add),
                    label: const Text('Tạo chủ đề mới'),
                  ),
                ),
                field('pronunciation', 'Phiên âm (tùy chọn)'),
                field('part_of_speech', 'Loại từ (tùy chọn)', maxLength: 50),
                field(
                  'example_sentence',
                  'Câu ví dụ (tùy chọn)',
                  maxLength: 3000,
                  lines: 3,
                ),
                field(
                  'example_translation',
                  'Dịch ví dụ (tùy chọn)',
                  maxLength: 3000,
                  lines: 3,
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                FilledButton.icon(
                  onPressed: saving ? null : save,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(saving ? 'Đang lưu…' : 'Lưu từ'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
