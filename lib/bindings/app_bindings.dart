import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import '../controllers/home_controller.dart';
import '../controllers/profile_controller.dart';
import '../controllers/vocabulary_controller.dart';
import '../controllers/test_controller.dart';
import '../controllers/vocab_quiz_controller.dart';

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    // Core controllers - put permanently
    if (!Get.isRegistered<AuthController>()) {
      Get.put<AuthController>(AuthController(), permanent: true);
    }
  }
}

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<HomeController>(() => HomeController());
  }
}

class ProfileBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ProfileController>(() => ProfileController());
  }
}

class VocabularyBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<VocabularyController>(() => VocabularyController());
  }
}

class TestBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<TestController>(() => TestController());
  }
}

class VocabQuizBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<VocabQuizController>(() => VocabQuizController());
  }
}
