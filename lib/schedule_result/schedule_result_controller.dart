import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lite_storage/lite_storage.dart';
import 'package:flutter_gemini/flutter_gemini.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:shimmer/shimmer.dart';
import 'package:intl/intl.dart';

import '../mediator/i_mediator.dart';

class ScheduleResultController extends GetxController {
  final IMediator _mediator;

  ScheduleResultController(this._mediator);

  final Rx<Map<String, dynamic>?> agenda = Rx<Map<String, dynamic>?>(null);
  final RxString aiAnalysis = ''.obs;
  final RxBool isLoading = true.obs;
  final RxBool hasError = false.obs;
  final RxString errorMessage = ''.obs;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments as Map<String, dynamic>?;
    if (args != null && args.containsKey('agenda')) {
      agenda.value = args['agenda'];
      _generateAnalysis(agenda.value!);
    } else {
      hasError.value = true;
      errorMessage.value = 'Failed to load schedule details.';
      isLoading.value = false;
    }
  }

  Future<void> _generateAnalysis(Map<String, dynamic> item) async {
    isLoading.value = true;
    hasError.value = false;
    errorMessage.value = '';

    try {
      final title = item['title'] ?? 'Unknown Task';
      final desc = item['description'] ?? 'No description';
      final category = item['category'] ?? 'Task';
      final dateStr = item['dateTime'] as String;
      final dt = DateTime.parse(dateStr);
      final formattedDt = DateFormat('EEE, dd MMM yyyy HH:mm').format(dt);

      final lang = LiteStorage.read('language') as String? ?? 'English';

      final buffer = StringBuffer();
      buffer.writeln('Analyze this specific task and provide an optimal, efficient schedule or tips on how to prepare for it.');
      buffer.writeln('Also point out what the priority should be. Keep it highly relevant and structured.');
      buffer.writeln('IMPORTANT: You MUST write your entire response natively in $lang.');
      buffer.writeln('--- Task Details ---');
      buffer.writeln('Title: $title');
      buffer.writeln('Category: $category');
      buffer.writeln('Time: $formattedDt');
      buffer.writeln('Description: $desc');

      final gemini = Gemini.instance;
      final response = await gemini.text(buffer.toString());

      if (response?.output != null && response!.output!.isNotEmpty) {
        aiAnalysis.value = response.output!;
      } else {
        throw Exception('Empty response from Gemini');
      }
    } catch (e) {
      hasError.value = true;
      errorMessage.value = 'Failed to generate AI Analysis: ${e.toString()}';
    } finally {
      isLoading.value = false;
    }
  }

  void goBack() => Get.back();

  static Widget build() => const ScheduleResultView();
}

class ScheduleResultView extends StatelessWidget {
  const ScheduleResultView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ScheduleResultController>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: controller.goBack,
        ),
        title: Text(
          'schedule_result'.tr,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: theme.scaffoldBackgroundColor,
        foregroundColor: isDark ? Colors.white : Colors.black,
      ),
      body: Obx(() {
        if (controller.agenda.value == null && controller.hasError.value) {
          return Center(child: Text(controller.errorMessage.value));
        }

        final item = controller.agenda.value!;
        final title = item['title'] ?? '';
        final desc = item['description'] ?? '';
        final category = item['category'] ?? 'Task';
        final dateStr = item['dateTime'] as String;
        final dt = DateTime.parse(dateStr);
        final formattedDt = DateFormat('EE, dd MMM yyyy - HH:mm').format(dt);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Banner Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark 
                      ? [const Color(0xFF2D3748), const Color(0xFF1A202C)]
                      : [const Color(0xFF667EEA), const Color(0xFF764BA2)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: isDark ? Colors.black26 : const Color(0xFF667EEA).withOpacity(0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    )
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        category,
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    if (desc.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        desc,
                        style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 14),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Icon(Icons.access_time_rounded, color: Colors.white70, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          formattedDt,
                          style: const TextStyle(color: Colors.white70, fontSize: 14),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              
              // AI Analysis Section
              Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  Text(
                    'ai_analysis'.tr,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (controller.isLoading.value) ...[
                _buildLoadingState(),
              ] else if (controller.hasError.value) ...[
                _buildErrorState(theme, controller.errorMessage.value),
              ] else ...[
                _buildAnalysisContent(theme, controller.aiAnalysis.value),
              ],
            ],
          ),
        );
      }),
    );
  }

  Widget _buildLoadingState() {
    return Column(
      children: List.generate(
        3,
        (index) => Shimmer.fromColors(
          baseColor: Colors.grey.withOpacity(0.2),
          highlightColor: Colors.grey.withOpacity(0.1),
          child: Container(
            height: 16,
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(ThemeData theme, String message) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.red.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: Colors.red),
          const SizedBox(width: 12),
          Expanded(child: Text(message, style: const TextStyle(color: Colors.red))),
        ],
      ),
    );
  }

  Widget _buildAnalysisContent(ThemeData theme, String content) {
    return MarkdownBody(
      data: content,
      styleSheet: MarkdownStyleSheet.fromTheme(theme).copyWith(
        p: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
        h1: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, height: 1.6),
        h2: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, height: 1.5),
        h3: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
        listBullet: theme.textTheme.bodyMedium,
      ),
    );
  }
}
