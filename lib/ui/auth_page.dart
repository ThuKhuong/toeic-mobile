import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import 'toeic_theme.dart';
import 'toeic_widgets.dart';

class AuthPage extends StatelessWidget {
  final bool register;
  const AuthPage({super.key, this.register = false});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<AuthController>();
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 28,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const StudyBrand(),
                    const SizedBox(height: 28),
                    const SizedBox(height: 28),
                    Text(
                      register ? 'Tạo tài khoản' : 'Đăng nhập',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      register
                          ? 'Nhập thông tin để tạo tài khoản.'
                          : 'Nhập email và mật khẩu của bạn.',
                      style: const TextStyle(color: ToeicColors.muted),
                    ),
                    const SizedBox(height: 24),
                    Form(
                      key: register ? c.registerFormKey : c.loginFormKey,
                      child: AutofillGroup(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (register) ...[
                              TextFormField(
                                controller: c.registerUsernameController,
                                textInputAction: TextInputAction.next,
                                autofillHints: const [AutofillHints.name],
                                decoration: const InputDecoration(
                                  labelText: 'Họ và tên',
                                  prefixIcon: Icon(Icons.person_outline),
                                ),
                                validator: (value) =>
                                    (value?.trim().isEmpty ?? true)
                                    ? 'Vui lòng nhập họ tên'
                                    : null,
                              ),
                              const SizedBox(height: 16),
                            ],
                            TextFormField(
                              controller: register
                                  ? c.registerEmailController
                                  : c.loginEmailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                              autocorrect: false,
                              decoration: const InputDecoration(
                                labelText: 'Email',
                                hintText: 'ban@example.com',
                                prefixIcon: Icon(Icons.alternate_email),
                              ),
                              validator: (value) =>
                                  GetUtils.isEmail(value?.trim() ?? '')
                                  ? null
                                  : 'Vui lòng nhập email hợp lệ',
                            ),
                            const SizedBox(height: 16),
                            Obx(
                              () => TextFormField(
                                controller: register
                                    ? c.registerPasswordController
                                    : c.loginPasswordController,
                                obscureText: register
                                    ? c.obscureRegisterPassword.value
                                    : c.obscureLoginPassword.value,
                                autofillHints: [
                                  register
                                      ? AutofillHints.newPassword
                                      : AutofillHints.password,
                                ],
                                textInputAction: register
                                    ? TextInputAction.next
                                    : TextInputAction.done,
                                onFieldSubmitted: (_) {
                                  if (!register && !c.isLoading) {
                                    c.loginWithForm();
                                  }
                                },
                                decoration: InputDecoration(
                                  labelText: 'Mật khẩu',
                                  prefixIcon: const Icon(Icons.lock_outline),
                                  suffixIcon: IconButton(
                                    tooltip: 'Hiện / ẩn mật khẩu',
                                    onPressed: () => register
                                        ? c.obscureRegisterPassword.toggle()
                                        : c.obscureLoginPassword.toggle(),
                                    icon: const Icon(Icons.visibility_outlined),
                                  ),
                                ),
                                validator: (value) => (value?.length ?? 0) < 6
                                    ? 'Mật khẩu tối thiểu 6 ký tự'
                                    : null,
                              ),
                            ),
                            if (register) ...[
                              const SizedBox(height: 16),
                              Obx(
                                () => TextFormField(
                                  controller:
                                      c.registerConfirmPasswordController,
                                  obscureText:
                                      c.obscureRegisterConfirmPassword.value,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) {
                                    if (!c.isLoading) c.registerWithForm();
                                  },
                                  decoration: InputDecoration(
                                    labelText: 'Xác nhận mật khẩu',
                                    prefixIcon: const Icon(Icons.lock_outline),
                                    suffixIcon: IconButton(
                                      tooltip: 'Hiện / ẩn mật khẩu',
                                      onPressed: c
                                          .obscureRegisterConfirmPassword
                                          .toggle,
                                      icon: const Icon(
                                        Icons.visibility_outlined,
                                      ),
                                    ),
                                  ),
                                  validator: (value) =>
                                      value !=
                                              c
                                                  .registerPasswordController
                                                  .text ||
                                          (value?.isEmpty ?? true)
                                      ? 'Mật khẩu không khớp'
                                      : null,
                                ),
                              ),
                            ],
                            const SizedBox(height: 18),
                            Obx(() {
                              final message = register
                                  ? c.registerMessage.value
                                  : c.loginMessage.value;
                              final success =
                                  !register && c.loginMessageIsSuccess.value;
                              if (message.isEmpty) {
                                return const SizedBox.shrink();
                              }
                              return Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: success
                                      ? ToeicColors.mint
                                      : ToeicColors.peach,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  message,
                                  key: ValueKey(
                                    register
                                        ? 'register-feedback'
                                        : 'login-feedback',
                                  ),
                                  style: TextStyle(
                                    color: success
                                        ? ToeicColors.teal
                                        : ToeicColors.error,
                                  ),
                                ),
                              );
                            }),
                            Obx(
                              () => FilledButton(
                                onPressed: c.isLoading
                                    ? null
                                    : register
                                    ? c.registerWithForm
                                    : c.loginWithForm,
                                child: c.isLoading
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(
                                        register
                                            ? 'Tạo tài khoản'
                                            : 'Đăng nhập',
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Center(
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        alignment: WrapAlignment.center,
                        children: [
                          Text(
                            register
                                ? 'Đã có tài khoản?'
                                : 'Chưa có tài khoản?',
                            style: const TextStyle(color: ToeicColors.muted),
                          ),
                          TextButton(
                            onPressed: () {
                              if (register) {
                                c.loginMessage.value = '';
                                Get.offNamed('/login');
                              } else {
                                c.registerMessage.value = '';
                                Get.toNamed('/register');
                              }
                            },
                            child: Text(
                              register ? 'Đăng nhập' : 'Đăng ký ngay',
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
        ),
      ),
    );
  }
}
