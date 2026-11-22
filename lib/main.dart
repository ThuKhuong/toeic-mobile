import 'ui/study_message.dart';
import 'dart:async';
import 'services/learning_event_queue.dart';
import 'screens/vocab_quiz_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import 'bindings/app_bindings.dart';
import 'ui/toeic_theme.dart';
import 'controllers/auth_controller.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/vocabulary_screen.dart';
import 'screens/test_screen.dart';
import 'screens/profile_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GetStorage.init();
  const apiBaseUrl = String.fromEnvironment('API_BASE_URL');
  if (apiBaseUrl.isNotEmpty) {
    await GetStorage().write('api_base_url', apiBaseUrl);
  }

  // Kiểm tra token và tự động đăng nhập trước khi khởi động app
  final authController = Get.put(AuthController(), permanent: true);
  final isLoggedIn = await authController.verifyTokenAndAutoLogin();
  unawaited(LearningEventQueue.instance.flush());

  runApp(ToeicApp(initialRoute: isLoggedIn ? '/home' : '/login'));
}

class ToeicApp extends StatelessWidget {
  final String initialRoute;

  const ToeicApp({super.key, this.initialRoute = '/login'});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'TOEIC Learning App',
      debugShowCheckedModeBanner: false,
      theme: toeicTheme(),
      scaffoldMessengerKey: studyMessengerKey,
      initialBinding: InitialBinding(),
      initialRoute: initialRoute, // Tự động chuyển đến /home nếu đã đăng nhập
      getPages: [
        GetPage(
          name: '/vocab-quiz',
          page: () => const VocabQuizScreen(),
          binding: VocabQuizBinding(),
        ),
        GetPage(name: '/login', page: () => const LoginScreen()),
        GetPage(name: '/register', page: () => const RegisterScreen()),
        GetPage(
          name: '/home',
          page: () => const HomeScreen(),
          binding: HomeBinding(),
        ),
        GetPage(
          name: '/vocabulary',
          page: () => const VocabularyScreen(),
          binding: VocabularyBinding(),
        ),
        GetPage(
          name: '/test',
          page: () => const TestScreen(),
          binding: TestBinding(),
        ),
        GetPage(
          name: '/profile',
          page: () => const ProfileScreen(),
          binding: ProfileBinding(),
        ),
      ],
    );
  }
}
