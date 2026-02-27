import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../mediator/i_mediator.dart';

class AuthController extends GetxController {
  final IMediator _mediator;

  AuthController(this._mediator);

  static const String goToLogin = 'login';
  static const String goToSignUp = 'signup';
  static const String goToHome = 'home';

  final FirebaseAuth _auth = FirebaseAuth.instance;

  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final nameController = TextEditingController();

  final RxBool isLoading = false.obs;
  final RxBool isPasswordVisible = false.obs;

  @override
  void onClose() {
    emailController.dispose();
    passwordController.dispose();
    nameController.dispose();
    super.onClose();
  }

  void togglePasswordVisibility() {
    isPasswordVisible.value = !isPasswordVisible.value;
  }

  Future<void> login() async {
    if (emailController.text.trim().isEmpty || passwordController.text.trim().isEmpty) {
      Get.snackbar('Error', 'Please fill in all fields',
          snackPosition: SnackPosition.TOP,
          margin: const EdgeInsets.all(16),
          backgroundColor: Colors.redAccent,
          colorText: Colors.white);
      return;
    }
    try {
      isLoading.value = true;
      await _auth.signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );
      _mediator.navigateTo(goToHome);
    } on FirebaseAuthException catch (e) {
      Get.snackbar('Login Error', e.message ?? e.toString(),
          snackPosition: SnackPosition.TOP,
          margin: const EdgeInsets.all(16),
          backgroundColor: Colors.redAccent,
          colorText: Colors.white);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> signUp() async {
    if (emailController.text.trim().isEmpty || 
        passwordController.text.trim().isEmpty || 
        nameController.text.trim().isEmpty) {
      Get.snackbar('Error', 'Please fill in all fields',
          snackPosition: SnackPosition.TOP,
          margin: const EdgeInsets.all(16),
          backgroundColor: Colors.redAccent,
          colorText: Colors.white);
      return;
    }
    try {
      isLoading.value = true;
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );
      
      await userCredential.user?.updateDisplayName(nameController.text.trim());
      
      _mediator.navigateTo(goToHome);
    } on FirebaseAuthException catch (e) {
      Get.snackbar('Sign Up Error', e.message ?? e.toString(),
          snackPosition: SnackPosition.TOP,
          margin: const EdgeInsets.all(16),
          backgroundColor: Colors.redAccent,
          colorText: Colors.white);
    } finally {
      isLoading.value = false;
    }
  }

  void navigateToSignUp() {
    emailController.clear();
    passwordController.clear();
    nameController.clear();
    _mediator.navigateTo(goToSignUp);
  }

  void navigateToLogin() {
    emailController.clear();
    passwordController.clear();
    nameController.clear();
    _mediator.navigateTo(goToLogin);
  }

  static Bindings bindings(IMediator mediator) => BindingsBuilder(() {
        Get.lazyPut(() => AuthController(mediator));
      });
}
