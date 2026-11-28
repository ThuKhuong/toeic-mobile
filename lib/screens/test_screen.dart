import '../ui/study_network_image.dart';
import '../core/api_config.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../controllers/test_controller.dart';
import '../ui/toeic_theme.dart';
import '../ui/toeic_widgets.dart';
import 'test_history_screen.dart';

class TestScreen extends StatefulWidget {
  final int? attemptId;
  const TestScreen({super.key, this.attemptId});
  @override
  State<TestScreen> createState() => _TestScreenState();
}

class _TestScreenState extends State<TestScreen> with WidgetsBindingObserver {
  late final TestController c;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    c = Get.isRegistered<TestController>()
        ? Get.find<TestController>()
        : Get.put(TestController());
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final attemptId = widget.attemptId ?? c.resumableAttemptId;
      if (attemptId == null || c.isTestActive) return;
      while (c.isLoading && mounted && !c.isClosed) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      if (mounted && !c.isClosed) await c.resumeAttempt(attemptId);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      c.pauseAttempt();
    }
    if (state == AppLifecycleState.resumed) {
      c.continueActive();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  String _media(dynamic value) {
    final path = value?.toString().trim() ?? '';
    if (path.isEmpty) return '';
    return resolveMediaUrl(
      path,
      apiBaseUrl: resolveApiBaseUrl(
        storedBaseUrl: GetStorage().read('api_base_url'),
      ),
    );
  }

  Future<bool> _confirmExit() async {
    if (c.isSubmitting) return false;
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Rời bài đang làm?'),
            content: const Text(
              'Tiến độ sẽ được lưu để tiếp tục từ lịch sử. Luyện theo Part tạm dừng thời gian; đề thi thử toàn bộ vẫn tính giờ khi rời bài.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Tiếp tục làm'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Rời bài'),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) => Obx(
    () => PopScope(
      canPop: !c.isTestActive,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop && await _confirmExit()) c.resetTest();
      },
      child: StudyScaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: c.isTestActive
              ? IconButton(
                  tooltip: 'Rời bài thi',
                  onPressed: () async {
                    if (await _confirmExit()) c.resetTest();
                  },
                  icon: const Icon(Icons.close),
                )
              : null,
          title: Text(c.isTestActive ? 'Phòng luyện thi' : 'Luyện đề TOEIC'),
          actions: [
            if (c.isTestActive)
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: StudyTag(
                    c.formatTime(c.timeRemaining),
                    color: c.timeRemaining < 60
                        ? ToeicColors.error
                        : ToeicColors.teal,
                  ),
                ),
              )
            else
              IconButton(
                tooltip: 'Lịch sử',
                onPressed: () => Get.to(() => const TestHistoryScreen()),
                icon: const Icon(Icons.history),
              ),
          ],
        ),
        bottomNavigationBar: c.isTestActive
            ? _controls()
            : const StudyNavigation(selected: 1),
        body: c.isLoading
            ? const Center(child: CircularProgressIndicator())
            : c.isTestActive
            ? _attempt()
            : _catalog(),
      ),
    ),
  );

  Widget _catalog() => RefreshIndicator(
    onRefresh: () => c.loadTests(part: c.selectedPart),
    child: SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: StudyPage(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _filter(null, 'Tất cả'),
                  for (int part = 1; part <= 7; part++)
                    _filter(part, 'Part $part'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    c.selectedPart == null
                        ? 'Danh sách đề thi'
                        : 'Đề luyện Part ${c.selectedPart}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Text(
                  '${c.tests.length} đề',
                  style: const TextStyle(color: ToeicColors.muted, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (c.tests.isEmpty)
              StudyEmpty(
                title: 'Chưa có đề phù hợp',
                onRetry: () => c.loadTests(part: c.selectedPart),
              ),
            StudyAdaptiveGrid(
              children: c.tests
                  .map(
                    (test) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  StudyTag(
                                    test['test_type'] == 'full_test'
                                        ? 'ĐỀ TỔNG HỢP'
                                        : 'LUYỆN TẬP',
                                  ),
                                  for (final part
                                      in (test['parts'] as List? ?? []))
                                    StudyTag(
                                      'P$part',
                                      color: ToeicColors.muted,
                                      background: ToeicColors.background,
                                    ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                test['test_name']?.toString() ?? 'Đề TOEIC',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              if ((test['description']?.toString() ?? '')
                                  .isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  test['description'].toString(),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: ToeicColors.muted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 14,
                                runSpacing: 6,
                                children: [
                                  _meta(
                                    Icons.quiz_outlined,
                                    '${test['total_questions'] ?? 0} câu hỏi',
                                  ),
                                  _meta(
                                    Icons.schedule,
                                    '${test['time_limit'] ?? 60} phút',
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton(
                                  onPressed:
                                      studyInt(test['total_questions']) == 0
                                      ? null
                                      : () => c.startTest(test),
                                  child: const Text('Bắt đầu làm bài'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    ),
  );
  Widget _filter(int? part, String title) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      label: Text(title),
      selected: c.selectedPart == part,
      onSelected: (_) => c.setFilter(part),
    ),
  );
  Widget _meta(IconData icon, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 17, color: ToeicColors.muted),
      const SizedBox(width: 6),
      Text(
        text,
        style: const TextStyle(fontSize: 12, color: ToeicColors.muted),
      ),
    ],
  );

  Widget _attempt() {
    final q = c.currentQuestion;
    if (q == null) {
      return const StudyEmpty(
        title: 'Không có câu hỏi',
        message: 'Hãy quay lại danh sách đề.',
      );
    }
    final audio = q['material_audio'] ?? q['audio_url'];
    final indices = c.visibleQuestionIndices;
    return SingleChildScrollView(
      key: ValueKey(indices.first),
      child: StudyPage(
        maxWidth: 860,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              c.currentTest?['test_name']?.toString() ?? 'Luyện thi TOEIC',
              style: const TextStyle(color: ToeicColors.muted),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    indices.length > 1
                        ? 'Câu ${indices.first + 1}–${indices.last + 1} / ${c.questions.length}'
                        : 'Câu ${c.currentQuestionIndex + 1} / ${c.questions.length}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                TextButton.icon(
                  onPressed: _questionSheet,
                  icon: const Icon(Icons.grid_view_rounded, size: 17),
                  label: const Text('Số câu'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(
                value: c.questions.isEmpty
                    ? 0
                    : c.answeredCount / c.questions.length,
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Đã trả lời ${c.answeredCount}/${c.questions.length} câu',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            // Chỉ hiển thị cảnh báo khi lưu tiến độ thất bại; trạng thái
            // đồng bộ thành công / sự kiện học tập chạy ngầm, không hiện ra.
            if (c.syncMessage.value.startsWith('Chưa đồng bộ') ||
                c.syncMessage.value.startsWith('Tài khoản'))
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  c.syncMessage.value,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: const Color(0xFFB45309),
                  ),
                ),
              ),
            const SizedBox(height: 22),
            if (audio != null && audio.toString().isNotEmpty) ...[
              Card(
                color: ToeicColors.mint,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: const Color(0xFFE0F7F3),
                          foregroundColor: ToeicColors.teal,
                          side: const BorderSide(color: Color(0xFFA7E8DC)),
                        ),
                        onPressed: () => c.playAudio(audio.toString()),
                        icon: Icon(
                          c.isPlayingAudio && c.currentAudioUrl == audio
                              ? Icons.pause
                              : Icons.play_arrow,
                          size: 18,
                          color: ToeicColors.teal,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Bài nghe',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      Expanded(
                        child: Slider(
                          value: c.audioPosition.inMilliseconds.toDouble().clamp(
                            0,
                            c.audioDuration.inMilliseconds.toDouble().clamp(
                              1,
                              double.infinity,
                            ),
                          ),
                          max: c.audioDuration.inMilliseconds.toDouble().clamp(
                            1,
                            double.infinity,
                          ),
                          onChanged: c.audioDuration.inMilliseconds > 0
                              ? (value) => c.seekAudio(
                                  Duration(milliseconds: value.toInt()),
                                )
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            for (final index in indices)
              ..._questionWidgets(
                index,
                showPassage:
                    ![6, 7].contains(studyInt(q['part_number'])) ||
                    index == indices.first,
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _questionWidgets(int index, {bool showPassage = true}) {
    final q = c.questions[index];
    final part = studyInt(q['part_number']);
    final selected = c.selectedAnswers[index];
    final choices = q['choices'] as List? ?? [];
    final passages = q['passages'] as List? ?? [];
    return [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Câu ${index + 1}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              StudyTag('PART $part · ${part <= 4 ? 'LISTENING' : 'READING'}'),
              const SizedBox(height: 18),
              if (part != 2 &&
                  showPassage &&
                  studyShowsQuestionImage(q) &&
                  (q['image_url'] != null || q['group_image_url'] != null))
                _image(q['image_url'] ?? q['group_image_url']),
              if (part != 2 && showPassage && passages.isEmpty) ...[
                if (q['passage_image_url'] != null &&
                    studyShowsQuestionImage(q) &&
                    q['passage_image_url'] != q['image_url'])
                  _image(q['passage_image_url']),
                if ((q['passage_content']?.toString() ?? '').isNotEmpty)
                  _passage(q['passage_title'], q['passage_content']),
              ],
              for (final passage
                  in part == 2 || !showPassage ? [] : passages) ...[
                if (studyShowsQuestionImage(q) && passage['image_url'] != null)
                  _image(passage['image_url']),
                _passage(passage['title'], passage['content']),
              ],
              Text(
                part == 2
                    ? 'Nghe câu hỏi hoặc lời nói và chọn câu đáp lại phù hợp: A, B hoặc C.'
                    : (q['question_text']?.toString() ?? '').isNotEmpty
                    ? q['question_text'].toString()
                    : 'Lắng nghe và chọn đáp án đúng.',
                style: const TextStyle(
                  fontSize: 18,
                  height: 1.65,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 22),
      const Text(
        'CHỌN MỘT ĐÁP ÁN',
        style: TextStyle(
          fontSize: 10,
          letterSpacing: 1.5,
          color: ToeicColors.muted,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 12),
      for (final choice in choices)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Semantics(
            selected: selected == choice['choice_label'],
            button: true,
            child: Material(
              color: selected == choice['choice_label']
                  ? ToeicColors.mint
                  : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: selected == choice['choice_label']
                      ? ToeicColors.teal
                      : ToeicColors.line,
                  width: selected == choice['choice_label'] ? 1.5 : 1,
                ),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: c.isSubmitting
                    ? null
                    : () => c.selectAnswerAt(
                        index,
                        choice['choice_label'].toString(),
                      ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 17,
                        backgroundColor: selected == choice['choice_label']
                            ? ToeicColors.teal
                            : ToeicColors.background,
                        child: Text(
                          choice['choice_label'].toString(),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: selected == choice['choice_label']
                                ? Colors.white
                                : ToeicColors.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          part <= 2
                              ? 'Đáp án ${choice['choice_label']}'
                              : choice['choice_text']?.toString() ?? '',
                          style: const TextStyle(fontSize: 16, height: 1.5),
                        ),
                      ),
                      if (selected == choice['choice_label'])
                        const Icon(
                          Icons.check_circle,
                          size: 19,
                          color: ToeicColors.teal,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      const SizedBox(height: 20),
    ];
  }

  Widget _passage(dynamic title, dynamic content) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 20),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: ToeicColors.background,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if ((title?.toString() ?? '').isNotEmpty) ...[
          Text(
            title.toString(),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
        ],
        Text(content?.toString() ?? '', style: const TextStyle(height: 1.7)),
      ],
    ),
  );
  Widget _image(dynamic path) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: ZoomableStudyImage(url: _media(path), maxHeight: 280),
  );
  void _questionSheet() => showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .55,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bảng câu hỏi',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              const Text(
                'Ô xanh: đã trả lời · Viền đậm: câu hiện tại',
                style: TextStyle(color: ToeicColors.muted, fontSize: 12),
              ),
              const SizedBox(height: 18),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 64,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                  ),
                  itemCount: c.questions.length,
                  itemBuilder: (_, index) => OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      backgroundColor: c.selectedAnswers.containsKey(index)
                          ? ToeicColors.mint
                          : Colors.white,
                      side: BorderSide(
                        color: index == c.currentQuestionIndex
                            ? ToeicColors.ink
                            : ToeicColors.line,
                        width: index == c.currentQuestionIndex ? 2 : 1,
                      ),
                    ),
                    onPressed: () {
                      c.goToQuestion(index);
                      Navigator.pop(context);
                    },
                    child: Text('${index + 1}'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  Widget _controls() => SafeArea(
    child: Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: ToeicColors.line)),
      ),
      child: Row(
        children: [
          IconButton.outlined(
            tooltip: 'Câu trước',
            onPressed: c.visibleQuestionIndices.first == 0 || c.isSubmitting
                ? null
                : c.previousQuestion,
            icon: const Icon(Icons.arrow_back),
          ),
          const SizedBox(width: 12),
          if (c.visibleQuestionIndices.last < c.questions.length - 1) ...[
            Expanded(
              child: FilledButton(
                onPressed: c.isSubmitting ? null : c.nextQuestion,
                child: Text(
                  c.visibleQuestionIndices.length > 1
                      ? 'Nhóm tiếp theo'
                      : 'Câu tiếp theo',
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: c.isSubmitting
                ? const Center(child: CircularProgressIndicator())
                : OutlinedButton(
                    onPressed: () async {
                      final submit = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Nộp bài luyện tập?'),
                          content: Text(
                            'Bạn đã trả lời ${c.answeredCount}/${c.questions.length} câu. Các câu bỏ trống sẽ không được tính đúng.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Làm tiếp'),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text('Nộp bài'),
                            ),
                          ],
                        ),
                      );
                      if (submit == true) await c.submitTest();
                    },
                    child: const Text('Nộp bài'),
                  ),
          ),
        ],
      ),
    ),
  );
}
