import 'dart:developer' show log;
import 'package:flutter/material.dart';
import 'package:flutter_gemini/flutter_gemini.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:online_checker/online_checker.dart' show OnlineChecker;
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:lite_storage/lite_storage.dart';
import 'package:shimmer/shimmer.dart';

import '../mediator/i_mediator.dart';

class SummaryController extends GetxController {
  final IMediator _mediator;

  SummaryController(this._mediator);

  // Observable state
  final RxString summary = ''.obs;
  final RxBool isLoading = false.obs;
  final RxBool hasError = false.obs;
  final RxString errorMessage = ''.obs;
  final RxString lastUpdated = ''.obs;

  @override
  void onInit() {
    super.onInit();
    _loadCachedSummary();
  }

  void _loadCachedSummary() {
    final summaries = _mediator.data.summaryItems;
    if (summaries.isNotEmpty) {
      final latestSummary = summaries.last;
      summary.value = latestSummary['content'] as String? ?? '';
      lastUpdated.value = latestSummary['updatedAt'] as String? ?? '';
    }
  }

  Future<void> generateSummary() async {
    // Check connection
    if (!await OnlineChecker.isConnect()) {
      Get.snackbar(
        'No Internet',
        'Please check your connection.',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
      return;
    }

    final agendas = _mediator.data.agendaItems;
    if (agendas.isEmpty) {
      hasError.value = true;
      errorMessage.value = 'No agendas to summarize.';
      return;
    }

    isLoading.value = true;
    hasError.value = false;
    errorMessage.value = '';

    try {
      final prompt = _buildPrompt(agendas);
      final gemini = Gemini.instance;
      // Note: flutter_gemini might have different method names based on version
      // response = await gemini.prompt(parts: [Part.text(prompt)]); // Older
      // response = await gemini.text(prompt); // Newer
      final response = await gemini.text(prompt);

      if (response?.output != null && response!.output!.isNotEmpty) {
        summary.value = response.output!;
        lastUpdated.value = DateTime.now().toIso8601String();
        _saveSummary(summary.value);
      } else {
        throw Exception('Empty response from Gemini');
      }
    } catch (e) {
      hasError.value = true;
      errorMessage.value = 'Failed: ${e.toString()}';
    } finally {
      isLoading.value = false;
    }
  }

  String _buildPrompt(List<Map<String, dynamic>> agendas) {
    final lang = LiteStorage.read('language') as String? ?? 'English';
    
    final buffer = StringBuffer();
    buffer.writeln('Summarize my upcoming schedule accurately.');
    buffer.writeln('Highlight conflicts and provide time management tips.');
    buffer.writeln('IMPORTANT: You MUST write your entire response natively in $lang.');
    buffer.writeln('Items:');
    for (var a in agendas) {
      final dt = DateTime.parse(a['dateTime']);
      buffer.writeln(
        '- ${a['title']} at ${DateFormat('EEE, dd MMM HH:mm').format(dt)}: ${a['description'] ?? ""}',
      );
    }
    return buffer.toString();
  }

  void _saveSummary(String content) {
    final summaryData = {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'content': content,
      'updatedAt': DateTime.now().toIso8601String(),
    };

    final summaries = _mediator.data.summaryItems;
    if (summaries.isNotEmpty) {
      summaryData['id'] = summaries.first['id'].toString();
      _mediator.data.updateSummaryItem(summaryData);
    } else {
      _mediator.data.addSummaryItem(summaryData);
    }
  }

  String get formattedLastUpdated {
    if (lastUpdated.value.isEmpty) return '';
    try {
      return DateFormat(
        'dd MMM, HH:mm',
      ).format(DateTime.parse(lastUpdated.value));
    } catch (_) {
      return '';
    }
  }

  static Widget build() => const _SummaryView();
  static Bindings bindings(IMediator mediator) =>
      BindingsBuilder(() => Get.lazyPut(() => SummaryController(mediator)));
}

class _SummaryView extends StatelessWidget {
  const _SummaryView();

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<SummaryController>();
    final theme = Theme.of(context);

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(theme, controller),
            const SizedBox(height: 24),
            Obx(() {
              if (controller.isLoading.value) {
                return _buildLoadingState();
              }
              if (controller.hasError.value) {
                return _buildErrorState(theme, controller);
              }
              if (controller.summary.value.isEmpty) {
                return _buildEmptyState(theme, controller);
              }
              return _buildSummaryContent(theme, controller);
            }),
          ],
        ),
      ),
      floatingActionButton: Obx(
        () => Padding(
          padding: const EdgeInsets.only(bottom: 100.0),
          child: FloatingActionButton.extended(
            onPressed: controller.isLoading.value
                ? null
                : controller.generateSummary,
            label: Text('refresh_summary'.tr),
            icon: const Icon(Icons.auto_awesome_rounded),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme, SummaryController controller) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.summarize_rounded,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'intelligence_report'.tr,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Obx(
                () => Text(
                  controller.lastUpdated.value.isEmpty
                      ? 'No summary generated yet'
                      : 'Last updated: ${controller.formattedLastUpdated}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.outline,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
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
            height: 100,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(ThemeData theme, SummaryController controller) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 48,
              color: Colors.red,
            ),
            const SizedBox(height: 16),
            Text(controller.errorMessage.value, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme, SummaryController controller) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(
              Icons.auto_awesome_rounded,
              size: 64,
              color: theme.colorScheme.primary.withOpacity(0.1),
            ),
            const SizedBox(height: 16),
            Text(
              'generate_summary_hint'.tr,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryContent(ThemeData theme, SummaryController controller) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceVariant,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.colorScheme.primary.withOpacity(0.1)),
      ),
      child: Markdown(
        data: controller.summary.value,
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        styleSheet: MarkdownStyleSheet.fromTheme(theme).copyWith(
          p: theme.textTheme.bodyMedium,
          h1: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
          h2: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
          listBullet: theme.textTheme.bodyMedium,
        ),
      ),
    );
  }
}
