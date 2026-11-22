import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'toeic_theme.dart';

class StudyAuthFrame extends StatelessWidget {
  final Widget child;
  const StudyAuthFrame({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: LayoutBuilder(
      builder: (context, bounds) => Row(
        children: [
          if (bounds.maxWidth >= 900)
            Expanded(
              child: Container(
                height: double.infinity,
                decoration: const BoxDecoration(
                  color: Color(0xFFF0F3F1),
                  border: Border(right: BorderSide(color: ToeicColors.line)),
                ),
                padding: const EdgeInsets.all(56),
                child: SafeArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const StudyBrand(),
                      Expanded(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 360),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Không gian học tập\ncủa riêng bạn.',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.headlineLarge,
                                ),
                                const SizedBox(height: 20),
                                const Text(
                                  'Luyện từng kỹ năng, lưu từ vựng và theo dõi kết quả TOEIC tại một nơi.',
                                  style: TextStyle(
                                    color: ToeicColors.muted,
                                    height: 1.8,
                                  ),
                                ),
                                const SizedBox(height: 32),
                                for (final item in const [
                                  (
                                    Icons.headphones_outlined,
                                    'Listening & Reading',
                                  ),
                                  (
                                    Icons.menu_book_outlined,
                                    'Sổ từ vựng cá nhân',
                                  ),
                                  (
                                    Icons.insights_outlined,
                                    'Kết quả & tiến độ học tập',
                                  ),
                                ])
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 18),
                                    child: Row(
                                      children: [
                                        Icon(
                                          item.$1,
                                          size: 20,
                                          color: ToeicColors.teal,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            item.$2,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              color: ToeicColors.muted,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const Text(
                        'TOEIC Learning',
                        style: TextStyle(
                          color: ToeicColors.muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(
            child: ColoredBox(
              color: Colors.white,
              child: SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 448),
                          child: child,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Reuses the mobile destinations as a quiet sidebar on desktop.
class StudyScaffold extends StatelessWidget {
  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? bottomNavigationBar;
  const StudyScaffold({
    super.key,
    this.appBar,
    required this.body,
    this.bottomNavigationBar,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final navigation = bottomNavigationBar;
      if (constraints.maxWidth < 1000 || navigation is! StudyNavigation) {
        return Scaffold(
          appBar: appBar,
          body: body,
          bottomNavigationBar: bottomNavigationBar,
        );
      }
      const labels = ['Trang chủ', 'Luyện đề', 'Từ vựng', 'Hồ sơ'];
      const icons = [
        Icons.grid_view_outlined,
        Icons.article_outlined,
        Icons.menu_book_outlined,
        Icons.person_outline,
      ];
      return Material(
        color: ToeicColors.background,
        child: Row(
          children: [
            Container(
              width: 224,
              decoration: const BoxDecoration(
                color: Color(0xFFF3F4F6),
                border: Border(right: BorderSide(color: ToeicColors.line)),
              ),
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: StudyBrand(),
                    ),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(24, 20, 24, 12),
                      child: Text(
                        'Không gian học tập',
                        style: TextStyle(
                          fontSize: 12,
                          color: ToeicColors.muted,
                        ),
                      ),
                    ),
                    for (var i = 0; i < labels.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 3,
                        ),
                        child: Material(
                          color: navigation.selected == i
                              ? const Color(0xFFE6EFEB)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                          child: ListTile(
                            selected: navigation.selected == i,
                            selectedColor: ToeicColors.teal,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                            leading: Icon(icons[i], size: 20),
                            title: Text(labels[i]),
                            onTap: () => navigation.navigate(i),
                          ),
                        ),
                      ),
                    const Spacer(),
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'TOEIC Learning',
                        style: TextStyle(
                          fontSize: 11,
                          color: ToeicColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Scaffold(appBar: appBar, body: body),
            ),
          ],
        ),
      );
    },
  );
}

class StudyAdaptiveGrid extends StatelessWidget {
  final List<Widget> children;
  const StudyAdaptiveGrid({super.key, required this.children});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth >= 700 ? 2 : 1;
      final width = (constraints.maxWidth - (columns - 1) * 16) / columns;
      return Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}

class StudyNavigation extends StatelessWidget {
  final int selected;
  const StudyNavigation({super.key, required this.selected});
  void navigate(int index) {
    if (index != selected) {
      Get.offNamed(['/home', '/test', '/vocabulary', '/profile'][index]);
    }
  }

  @override
  Widget build(BuildContext context) => NavigationBar(
    selectedIndex: selected,
    onDestinationSelected: navigate,
    destinations: const [
      NavigationDestination(
        icon: Icon(Icons.grid_view_outlined),
        selectedIcon: Icon(Icons.grid_view_rounded),
        label: 'Trang chủ',
      ),
      NavigationDestination(
        icon: Icon(Icons.article_outlined),
        selectedIcon: Icon(Icons.article_rounded),
        label: 'Luyện đề',
      ),
      NavigationDestination(
        icon: Icon(Icons.menu_book_outlined),
        selectedIcon: Icon(Icons.menu_book_rounded),
        label: 'Từ vựng',
      ),
      NavigationDestination(
        icon: Icon(Icons.person_outline),
        selectedIcon: Icon(Icons.person),
        label: 'Hồ sơ',
      ),
    ],
  );
}

class StudyPage extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final double maxWidth;
  const StudyPage({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
    this.maxWidth = 1080,
  });
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding:
              constraints.maxWidth < 600 && padding == const EdgeInsets.all(24)
              ? const EdgeInsets.all(16)
              : padding,
          child: child,
        ),
      ),
    ),
  );
}

class StudyHeading extends StatelessWidget {
  final String title, subtitle;
  const StudyHeading({super.key, required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 8),
      Text(
        subtitle,
        style: const TextStyle(color: ToeicColors.muted, height: 1.5),
      ),
    ],
  );
}

class StudyTag extends StatelessWidget {
  final String text;
  final Color color, background;
  const StudyTag(
    this.text, {
    super.key,
    this.color = ToeicColors.teal,
    this.background = ToeicColors.mint,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(5),
    ),
    child: Text(
      text,
      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w500),
    ),
  );
}

class StudyEmpty extends StatelessWidget {
  final IconData icon;
  final String title, message;
  final VoidCallback? onRetry;
  const StudyEmpty({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.auto_stories_outlined,
    this.onRetry,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 32, color: const Color(0xFF8B9B94)),
        const SizedBox(height: 18),
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: ToeicColors.muted),
        ),
        if (onRetry != null) ...[
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Tải lại'),
          ),
        ],
      ],
    ),
  );
}

class StudyMetric extends StatelessWidget {
  final String value, label;
  final IconData icon;
  const StudyMetric({
    super.key,
    required this.value,
    required this.label,
    required this.icon,
  });
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              Icon(icon, color: ToeicColors.muted, size: 18),
            ],
          ),
          const SizedBox(height: 12),
          Text(value, style: Theme.of(context).textTheme.headlineMedium),
        ],
      ),
    ),
  );
}

class StudyBrand extends StatelessWidget {
  final bool light;
  const StudyBrand({super.key, this.light = false});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: light ? Colors.white.withValues(alpha: .13) : ToeicColors.teal,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Icon(Icons.menu_book_outlined, size: 21, color: Colors.white),
      ),
      const SizedBox(width: 9),
      Text(
        'TOEIC',
        style: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -.5,
          color: light ? Colors.white : ToeicColors.ink,
        ),
      ),
    ],
  );
}

int studyInt(dynamic value) => int.tryParse(value?.toString() ?? '') ?? 0;

bool studyShowsQuestionImage(Map<String, dynamic> question) {
  final part = studyInt(question['part_number']);
  if (part != 3 && part != 4) return true;
  return RegExp(
    r'\blook\s+at\s+the\s+graphic\b',
    caseSensitive: false,
  ).hasMatch(question['question_text']?.toString() ?? '');
}

String studyDate(dynamic value) {
  final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
  if (date == null) return 'Chưa hoàn tất';
  return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}
