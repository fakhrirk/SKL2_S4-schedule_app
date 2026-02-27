import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lite_storage/lite_storage.dart';

import '../mediator/i_mediator.dart';

class ProfileController extends GetxController {
  final IMediator _mediator;

  ProfileController(this._mediator);

  static final Rx<ThemeMode> themeMode = ThemeMode.system.obs;

  final RxString userName = ''.obs;
  final RxString language = 'English'.obs;

  @override
  void onInit() {
    super.onInit();
    _loadUserData();
  }

  void _loadUserData() {
    final user = FirebaseAuth.instance.currentUser;
    userName.value = user?.displayName ?? 'User';
    language.value = LiteStorage.read('language') as String? ?? 'English';
  }

  Future<void> updateName(String newName) async {
    if (newName.trim().isEmpty) return;
    try {
      await FirebaseAuth.instance.currentUser?.updateDisplayName(
        newName.trim(),
      );
      userName.value = newName.trim();
      Get.back();
      Get.snackbar(
        'Success',
        'Profile name updated',
        snackPosition: SnackPosition.TOP,
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to update name',
        snackPosition: SnackPosition.TOP,
      );
    }
  }

  void changeLanguage(String newLanguage) {
    language.value = newLanguage;
    LiteStorage.write('language', newLanguage);
    if (newLanguage == 'Bahasa Indonesia') {
      Get.updateLocale(const Locale('id', 'ID'));
    } else {
      Get.updateLocale(const Locale('en', 'US'));
    }
  }

  Future<void> logout() async {
    _mediator.data.clear();
    await FirebaseAuth.instance.signOut();
    Get.offAllNamed('login'); // Fallback direct route reset
    _mediator.navigateTo('login');
  }

  void changeTheme(String mode) {
    switch (mode) {
      case 'light':
        themeMode.value = ThemeMode.light;
        break;
      case 'dark':
        themeMode.value = ThemeMode.dark;
        break;
      default:
        themeMode.value = ThemeMode.system;
    }
    LiteStorage.write('theme_mode', mode);
  }

  static Widget build() => const _ProfileView();
  static Bindings bindings(IMediator mediator) =>
      BindingsBuilder(() => Get.lazyPut(() => ProfileController(mediator)));
}

class _ProfileView extends StatelessWidget {
  const _ProfileView();

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ProfileController>();
    final theme = Theme.of(context);

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(
          top: 55,
          left: 20,
          right: 20,
          bottom: 100,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildProfileHeader(theme, controller),
            const SizedBox(height: 32),
            Text(
              'settings'.tr,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildSettingsSection(theme, controller),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: controller.logout,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.withOpacity(0.1),
                  foregroundColor: Colors.red,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                icon: const Icon(Icons.logout_rounded),
                label: Text(
                  'logout'.tr,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditNameDialog(BuildContext context, ProfileController controller) {
    final nameController = TextEditingController(
      text: controller.userName.value,
    );
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('edit_name'.tr),
        content: TextField(
          controller: nameController,
          decoration: InputDecoration(
            labelText: 'full_name'.tr,
            border: const OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: Text('cancel'.tr)),
          TextButton(
            onPressed: () => controller.updateName(nameController.text),
            child: Text('save'.tr),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileHeader(ThemeData theme, ProfileController controller) {
    return Center(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: theme.colorScheme.primary, width: 2),
            ),
            child: const CircleAvatar(
              radius: 50,
              backgroundColor: Color(0xFFE0E7FF),
              child: Icon(
                Icons.person_rounded,
                size: 60,
                color: Color(0xFF667EEA),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Obx(
                () => Text(
                  controller.userName.value,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.edit_rounded, size: 20),
                onPressed: () => _showEditNameDialog(Get.context!, controller),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          Text(
            'personalize'.tr,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsSection(ThemeData theme, ProfileController controller) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: theme.dividerColor.withOpacity(0.1)),
      ),
      child: Column(
        children: [
          _buildThemeTile(
            'light_mode'.tr,
            Icons.light_mode_rounded,
            'light',
            theme,
            controller,
          ),
          Divider(
            indent: 56,
            endIndent: 20,
            height: 1,
            color: theme.dividerColor.withOpacity(0.1),
          ),
          _buildThemeTile(
            'dark_mode'.tr,
            Icons.dark_mode_rounded,
            'dark',
            theme,
            controller,
          ),
          Divider(
            indent: 56,
            endIndent: 20,
            height: 1,
            color: theme.dividerColor.withOpacity(0.1),
          ),
          _buildThemeTile(
            'follow_system'.tr,
            Icons.settings_brightness_rounded,
            'system',
            theme,
            controller,
          ),
          Divider(
            indent: 56,
            endIndent: 20,
            height: 1,
            color: theme.dividerColor.withOpacity(0.1),
          ),
          _buildLanguageTile(theme, controller),
        ],
      ),
    );
  }

  Widget _buildThemeTile(
    String title,
    IconData icon,
    String mode,
    ThemeData theme,
    ProfileController controller,
  ) {
    return Obx(() {
      final isSelected = _getCurrentModeString() == mode;

      return ListTile(
        leading: Icon(
          icon,
          color: isSelected
              ? theme.colorScheme.primary
              : theme.colorScheme.onSurfaceVariant,
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        trailing: isSelected
            ? Icon(Icons.check_circle_rounded, color: theme.colorScheme.primary)
            : null,
        onTap: () => controller.changeTheme(mode),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      );
    });
  }

  String _getCurrentModeString() {
    switch (ProfileController.themeMode.value) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      default:
        return 'system';
    }
  }

  Widget _buildLanguageTile(ThemeData theme, ProfileController controller) {
    return Obx(
      () => ExpansionTile(
        leading: Icon(
          Icons.language_rounded,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        title: Text('language'.tr),
        subtitle: Text(
          controller.language.value,
          style: TextStyle(color: theme.colorScheme.primary, fontSize: 12),
        ),
        shape: const Border(),
        children: [
          _buildLangOption('English', theme, controller),
          _buildLangOption('Bahasa Indonesia', theme, controller),
        ],
      ),
    );
  }

  Widget _buildLangOption(
    String lang,
    ThemeData theme,
    ProfileController controller,
  ) {
    return ListTile(
      contentPadding: const EdgeInsets.only(left: 72, right: 24),
      title: Text(lang),
      trailing: controller.language.value == lang
          ? Icon(Icons.check_circle_rounded, color: theme.colorScheme.primary)
          : null,
      onTap: () => controller.changeLanguage(lang),
    );
  }
}
