import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'toeic_theme.dart';
import 'toeic_widgets.dart';
import 'package:just_audio/just_audio.dart';
import 'package:get_storage/get_storage.dart';

class ResultPage extends StatefulWidget {
  final String title;
  final int correct, total, minutes;
  final List<Map<String, dynamic>> answers;
  final String? notice;
  const ResultPage({
    super.key,
    required this.title,
    required this.correct,
    required this.total,
    required this.minutes,
    required this.answers,
    this.notice,
  });
  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  String filter = 'all';
  AudioPlayer? _player;
  String? _audioUrl;
  bool _loadingAudio = false;

  String _media(dynamic value) {
    final path = value?.toString().trim() ?? '';
    if (path.isEmpty || path.startsWith('http') || path.startsWith('data:')) return path;
    const configured = String.fromEnvironment('API_BASE_URL');
    final base = configured.isNotEmpty ? configured :
        GetStorage().read('api_base_url')?.toString() ?? 'http://10.0.2.2:3000/api';
    return '${base.replaceFirst(RegExp(r'/api/?$'), '')}/${path.replaceFirst(RegExp(r'^/'), '')}';
  }

  Future<void> _play(String url) async {
    if (_loadingAudio) return;
    final player = _player ??= AudioPlayer();
    try {
      if (_audioUrl != url) {
        setState(() { _loadingAudio = true; _audioUrl = url; });
        await player.stop();
        await player.setUrl(url);
        if (!mounted) return;
        setState(() => _loadingAudio = false);
      } else if (player.playing && player.processingState != ProcessingState.completed) {
        await player.pause();
        return;
      }
      if (player.processingState == ProcessingState.completed) await player.seek(Duration.zero);
      await player.play();
    } catch (_) {
      if (mounted) {
        setState(() { _audioUrl = null; });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Không phát được bài nghe. Vui lòng thử lại.')));
      }
    } finally {
      if (mounted) setState(() => _loadingAudio = false);
    }
  }

  @override
  void dispose() {
    _player?.dispose();
    super.dispose();
  }

  Widget _audio(String url) => StreamBuilder<PlayerState>(
    stream: _player?.playerStateStream,
    builder: (context, snapshot) {
      final active = _audioUrl == url;
      final playing = active && (_player?.playing ?? false) && _player?.processingState != ProcessingState.completed;
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          IconButton.filled(
            tooltip: playing ? 'Tạm dừng' : 'Nghe lại',
            onPressed: _loadingAudio ? null : () => _play(url),
            icon: _loadingAudio && active
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : Icon(playing ? Icons.pause : Icons.play_arrow),
          ),
          const SizedBox(width: 12),
          const Text('Nghe lại bài nghe'),
        ]),
        if (active && _player != null)
          StreamBuilder<Duration>(
            stream: _player!.positionStream,
            builder: (context, position) {
              final duration = _player!.duration?.inMilliseconds.toDouble() ?? 0;
              return Slider(
                value: (position.data?.inMilliseconds.toDouble() ?? 0).clamp(0, duration > 0 ? duration : 1),
                max: duration > 0 ? duration : 1,
                onChanged: duration > 0 && !_loadingAudio ? (value) => _player!.seek(Duration(milliseconds: value.toInt())) : null,
              );
            },
          ),
      ]);
    },
  );
  @override
  Widget build(BuildContext context) {
    final percent = widget.total == 0
        ? 0
        : (widget.correct * 100 / widget.total).round();
    final indexed = widget.answers.asMap().entries.where((entry) {
      if (filter == 'wrong') return entry.value['is_correct'] != true;
      if (filter == 'blank') {
        return (entry.value['user_answer']?.toString() ?? '').isEmpty;
      }
      return true;
    }).toList();
    return Scaffold(
      appBar: AppBar(title: Text('Kết quả: ${widget.title}')),
      body: SingleChildScrollView(
        child: StudyPage(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const StudyHeading(

                title: 'Mỗi lần luyện,\nmột bước tiến.',
                subtitle: 'Nhìn lại đáp án để hiểu sâu hơn, nhớ lâu hơn.',
              ),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: ToeicColors.ink,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: [
                    SizedBox(
                      width: 126,
                      height: 126,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox.expand(
                            child: CircularProgressIndicator(
                              value: percent / 100,
                              strokeWidth: 8,
                              backgroundColor: const Color(0xFF315064),
                              color: const Color(0xFFADEAD6),
                              strokeCap: StrokeCap.round,
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '$percent%',
                                style: const TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                              const Text(
                                'Tỷ lệ đúng',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _summary(
                          '${widget.correct}/${widget.total}',
                          'Câu trả lời đúng',
                        ),
                        Container(width: 1, height: 36, color: Colors.white24),
                        _summary('${widget.minutes} phút', 'Thời gian làm bài'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                widget.notice ??
                    'Tỷ lệ đúng của bài luyện tập, không phải điểm TOEIC quy đổi.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 26),
              Text(
                'Xem lại câu trả lời',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final item in const [
                    ('all', 'Tất cả'),
                    ('wrong', 'Cần xem lại'),
                    ('blank', 'Bỏ trống'),
                  ])
                    ChoiceChip(
                      label: Text(item.$2),
                      selected: filter == item.$1,
                      onSelected: (_) => setState(() => filter = item.$1),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              if (indexed.isEmpty)
                const StudyEmpty(
                  title: 'Không có câu trong mục này',
                  message: 'Chọn bộ lọc khác để xem đáp án.',
                ),
              for (final entry in indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _question(context, entry.key, entry.value),
                ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => Get.offAllNamed('/home'),
                  icon: const Icon(Icons.grid_view_outlined, size: 18),
                  label: const Text('Về trang chủ'),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summary(String value, String label) => Column(
    children: [
      Text(
        value,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      const SizedBox(height: 4),
      Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
    ],
  );
  Widget _question(
    BuildContext context,
    int index,
    Map<String, dynamic> answer,
  ) {
    final correct = answer['is_correct'] == true;
    final chosen = answer['user_answer']?.toString() ?? '';
    final key = answer['correct_answer']?.toString() ?? '';
    final choices = answer['choices'] as List? ?? [];
    final part = studyInt(answer['part_number']);
    final audio = _media(answer['material_audio'] ?? answer['audio_url']);
    final images = [answer['image_url'], answer['group_image_url']]
        .where((value) => value != null && value.toString().trim().isNotEmpty)
        .map(_media).toSet();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'CÂU ${index + 1}',
                  style: const TextStyle(
                    fontSize: 11,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w700,
                    color: ToeicColors.muted,
                  ),
                ),
                const Spacer(),
                StudyTag(
                  correct
                      ? 'Đúng'
                      : chosen.isEmpty
                      ? 'Bỏ trống'
                      : 'Cần xem lại',
                  color: correct ? ToeicColors.teal : ToeicColors.coral,
                  background: correct ? ToeicColors.mint : ToeicColors.peach,
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (part >= 1 && part <= 4) ...[
              if (audio.isNotEmpty) ...[
                _audio(audio),
                const SizedBox(height: 12),
              ],
              for (final image in images)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Image.network(image, width: double.infinity, fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Không tải được hình ảnh của câu hỏi.'),
                    ),
                  ),
                ),
            ],
            Text(
              answer['question_text']?.toString() ?? '',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 18,
              runSpacing: 8,
              children: [
                Text(
                  'Bạn chọn: ${chosen.isEmpty ? '—' : chosen}',
                  style: const TextStyle(color: ToeicColors.muted),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Đáp án đúng: ',
                      style: TextStyle(color: ToeicColors.teal),
                    ),
                    Text(
                      key,
                      style: const TextStyle(
                        color: ToeicColors.teal,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (choices.isNotEmpty) ...[
              const SizedBox(height: 14),
              for (final choice in choices)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    '${choice['choice_label'] ?? choice['label']}. ${choice['choice_text'] ?? choice['text'] ?? ''}',
                    style: TextStyle(
                      color: (choice['choice_label'] ?? choice['label']) == key
                          ? ToeicColors.teal
                          : ToeicColors.ink,
                      fontWeight:
                          (choice['choice_label'] ?? choice['label']) == key
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ),
                  ),
                ),
            ],
            if ((answer['explanation']?.toString() ?? '').isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: ToeicColors.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.lightbulb_outline,
                          size: 18,
                          color: ToeicColors.teal,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          answer['part_number'].toString() == '2'
                              ? 'Lời giải tiếng Việt'
                              : 'Giải thích',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      answer['explanation'].toString(),
                      style: const TextStyle(height: 1.6),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
