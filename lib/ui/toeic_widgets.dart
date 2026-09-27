import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'toeic_theme.dart';

class StudyNavigation extends StatelessWidget {
  final int selected;
  const StudyNavigation({super.key, required this.selected});
  @override
  Widget build(BuildContext context) => NavigationBar(
    selectedIndex: selected,
    onDestinationSelected: (index) {
      if (index != selected) {
        Get.offNamed(['/home', '/test', '/vocabulary', '/profile'][index]);
      }
    },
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
  const StudyPage({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 820),
      child: Padding(padding: padding, child: child),
    ),
  );
}

class StudyHeading extends StatelessWidget {
  final String title, subtitle;
  const StudyHeading({
    super.key,
    required this.title,
    required this.subtitle,
  });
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
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      text,
      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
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
        CircleAvatar(
          radius: 34,
          backgroundColor: ToeicColors.mint,
          child: Icon(icon, size: 30, color: ToeicColors.teal),
        ),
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
          Icon(icon, color: ToeicColors.teal, size: 20),
          const SizedBox(height: 14),
          Text(value, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 4),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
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
          color: light ? Colors.white.withValues(alpha: .13) : ToeicColors.mint,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(
          Icons.graphic_eq_rounded,
          size: 21,
          color: light ? Colors.white : ToeicColors.teal,
        ),
      ),
      const SizedBox(width: 9),
      Text(
        'TOEIC',
        style: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.4,
          color: light ? Colors.white : ToeicColors.ink,
        ),
      ),

    ],
  );
}

int studyInt(dynamic value) => int.tryParse(value?.toString() ?? '') ?? 0;

String studyDate(dynamic value) {
  final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
  if (date == null) return 'Chưa hoàn tất';
  return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}
