// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/splash_controller.dart';

class SplashView extends GetView<SplashController> {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Obx(() {
          final error = controller.errorMessage.value;
          if (error != null) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.warning_amber_rounded, size: 40),
                  const SizedBox(height: 16),
                  Text(error, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: controller.checkSession,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          return const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.factory_outlined, size: 56),
              SizedBox(height: 16),
              Text('FactoryOne'),
              SizedBox(height: 24),
              CircularProgressIndicator(),
            ],
          );
        }),
      ),
    );
  }
}
