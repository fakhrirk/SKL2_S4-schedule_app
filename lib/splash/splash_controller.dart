import 'dart:developer' show log;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../mediator/i_mediator.dart';
import '../mediator/mediator.dart';

class SplashController extends GetxController {
  final IMediator _mediator;

  SplashController(this._mediator);

  static const String goToHome = 'home';
  static const String goToLogin = 'login';

  @override
  void onInit() {
    super.onInit();
    log('SplashController: onInit');
  }

  @override
  void onReady() {
    super.onReady();
    log('SplashController: onReady - starting navigation sequence');
    _navigateToHome();
  }

  Future<void> _navigateToHome() async {
    const duration = Duration(milliseconds: 2500);
    log('SplashController: Waiting for ${duration.inSeconds}s...');
    await Future.delayed(duration);
    
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        log('SplashController: User logged in. Requesting navigation to $goToHome');
        await _mediator.navigateTo(goToHome);
      } else {
        log('SplashController: User not logged in. Requesting navigation to $goToLogin');
        await _mediator.navigateTo(goToLogin);
      }
      log('SplashController: navigateTo call finished');
    } catch (e, stack) {
      log('SplashController: Navigation ERROR: $e');
      log(stack.toString());
    }
  }

  static Widget build() => const _SplashView();
  static Bindings bindings(IMediator mediator) => BindingsBuilder(() {
    Get.put(SplashController(mediator));
  });
}

class _SplashView extends GetView<SplashController> {
  const _SplashView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
          ),
        ),
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.event_note_rounded, size: 80, color: Colors.white),
              SizedBox(height: 24),
              Text(
                'Schedule App',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              SizedBox(height: 16),
              CircularProgressIndicator(color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}
