import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../mediator/i_mediator.dart';

class AgendaController extends GetxController {
  final IMediator _mediator;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  AgendaController(this._mediator);

  // Observable state
  final RxList<Map<String, dynamic>> agendas = <Map<String, dynamic>>[].obs;
  final RxBool isLoading = false.obs;
  final RxString searchQuery = ''.obs;
  final searchController = TextEditingController();
  final RxBool isSearchExpanded = false.obs;

  // Form controllers
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final Rx<DateTime> selectedDate = DateTime.now().obs;
  final Rx<TimeOfDay> selectedTime = TimeOfDay.now().obs;

  // Categories
  final List<String> categories = ['Project', 'Vacation', 'Meeting', 'Task', 'Others'];
  final RxString selectedCategory = 'Project'.obs;

  // Edit mode
  final RxnInt editingId = RxnInt();

  @override
  void onInit() {
    super.onInit();
    _loadAgendas();
    _syncFromFirestore();
  }

  @override
  void onClose() {
    titleController.dispose();
    descriptionController.dispose();
    searchController.dispose();
    super.onClose();
  }

  // Filtered agendas based on search query
  List<Map<String, dynamic>> get filteredAgendas {
    if (searchQuery.value.isEmpty) return agendas;
    return agendas.where((agenda) {
      final title = (agenda['title'] as String).toLowerCase();
      final desc = (agenda['description'] as String?)?.toLowerCase() ?? '';
      final query = searchQuery.value.toLowerCase();
      return title.contains(query) || desc.contains(query);
    }).toList();
  }

  // Group agendas by date
  Map<String, List<Map<String, dynamic>>> get groupedAgendas {
    final Map<String, List<Map<String, dynamic>>> groups = {};
    for (var agenda in filteredAgendas) {
      final dateString = agenda['dateTime'] as String;
      final date = DateTime.parse(dateString);
      final dateKey = DateFormat('yyyy-MM-dd').format(date);
      if (groups[dateKey] == null) {
        groups[dateKey] = [];
      }
      groups[dateKey]!.add(agenda);
    }
    return groups;
  }

  void onSearchChanged(String value) {
    searchQuery.value = value;
  }

  void clearSearch() {
    searchController.clear();
    searchQuery.value = '';
  }

  void _loadAgendas() {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    agendas.assignAll(_mediator.data.agendaItems.where((a) => a['userId'] == userId));
    _sortAgendas();
  }

  void _sortAgendas() {
    agendas.sort((a, b) {
      final dateA = DateTime.parse(a['dateTime'] as String);
      final dateB = DateTime.parse(b['dateTime'] as String);
      return dateA.compareTo(dateB);
    });
  }

  void _syncFromFirestore() async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) return;
      
      final snapshot = await _firestore.collection('agendas').where('userId', isEqualTo: userId).get();
      for (var doc in snapshot.docs) {
        final data = doc.data();
        if (agendas.indexWhere(
              (a) => a['id'].toString() == data['id'].toString(),
            ) ==
            -1) {
          _mediator.data.addAgendaItem(data);
        }
      }
      _loadAgendas();
    } catch (e) {
      debugPrint('Sync Firestore Error: $e');
    }
  }

  void showAddAgendaSheet(BuildContext context) {
    _resetForm();
    _showFormSheet(context, isEdit: false);
  }

  void showEditAgendaSheet(BuildContext context, Map<String, dynamic> agenda) {
    final idValue = agenda['id'];
    editingId.value = (idValue is String)
        ? int.tryParse(idValue)
        : idValue as int?;
    titleController.text = agenda['title'] as String;
    descriptionController.text = agenda['description'] as String? ?? '';
    final dateTime = DateTime.parse(agenda['dateTime'] as String);
    selectedDate.value = dateTime;
    selectedTime.value = TimeOfDay.fromDateTime(dateTime);
    selectedCategory.value = agenda['category'] as String? ?? categories.first;
    _showFormSheet(context, isEdit: true);
  }

  void _showFormSheet(BuildContext context, {required bool isEdit}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _AgendaFormSheet(isEdit: isEdit),
    );
  }

  void _resetForm() {
    editingId.value = null;
    titleController.clear();
    descriptionController.clear();
    selectedDate.value = DateTime.now();
    selectedTime.value = TimeOfDay.now();
    selectedCategory.value = categories.first;
  }

  Future<void> pickDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate.value,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (picked != null) {
      selectedDate.value = picked;
    }
  }

  Future<void> pickTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: selectedTime.value,
    );
    if (picked != null) {
      selectedTime.value = picked;
    }
  }

  void saveAgenda() async {
    if (titleController.text.trim().isEmpty) {
      Get.snackbar(
        'Error',
        'Title cannot be empty',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
      return;
    }

    final dateTime = DateTime(
      selectedDate.value.year,
      selectedDate.value.month,
      selectedDate.value.day,
      selectedTime.value.hour,
      selectedTime.value.minute,
    );

    final agendaStringId =
        editingId.value?.toString() ??
        DateTime.now().millisecondsSinceEpoch.toString();

    final agenda = {
      'id': agendaStringId,
      'title': titleController.text.trim(),
      'description': descriptionController.text.trim(),
      'dateTime': dateTime.toIso8601String(),
      'category': selectedCategory.value,
      'createdAt': DateTime.now().toIso8601String(),
      'userId': FirebaseAuth.instance.currentUser?.uid,
    };

    if (editingId.value != null) {
      _mediator.data.updateAgendaItem(agenda);
      Get.snackbar(
        'Success',
        'Agenda updated',
        snackPosition: SnackPosition.TOP,
      );
    } else {
      _mediator.data.addAgendaItem(agenda);
      Get.snackbar('Success', 'Agenda added', snackPosition: SnackPosition.TOP);
    }

    // Background sync to Firestore
    try {
      await _firestore.collection('agendas').doc(agendaStringId).set(agenda);
    } catch (e) {
      debugPrint('Firestore Save Error: $e');
    }

    _loadAgendas();
    Get.back();
    _resetForm();
    
    // Navigate to AI result screen to generate schedule tips
    Get.toNamed('/schedule-result', arguments: {'agenda': agenda});
  }

  void deleteAgenda(String id) {
    Get.dialog(
      AlertDialog(
        title: Text('delete'.tr),
        content: const Text('Are you sure you want to delete this agenda?'),
        actions: [
          TextButton(onPressed: () => Get.back(), child: Text('cancel'.tr)),
          TextButton(
            onPressed: () async {
              final idInt = int.tryParse(id);
              if (idInt != null) {
                _mediator.data.removeAgendaItem(idInt);
              }
              try {
                await _firestore.collection('agendas').doc(id).delete();
              } catch (e) {
                debugPrint('Firestore Delete Error: $e');
              }
              _loadAgendas();
              Get.back();
              Get.snackbar(
                'delete'.tr,
                'agenda_removed'.tr,
                snackPosition: SnackPosition.TOP,
              );
            },
            child: Text('delete'.tr, style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  String formatDate(String isoDate) {
    final date = DateTime.parse(isoDate);
    return DateFormat('EEE, dd MMM yyyy').format(date);
  }

  String formatTime(String isoDate) {
    final date = DateTime.parse(isoDate);
    return DateFormat('HH:mm').format(date);
  }

  bool isUpcoming(String isoDate) {
    final date = DateTime.parse(isoDate);
    return date.isAfter(DateTime.now());
  }

  static Widget build() => const _AgendaView();
  static Bindings bindings(IMediator mediator) =>
      BindingsBuilder(() => Get.lazyPut(() => AgendaController(mediator)));
}

class _AgendaView extends StatelessWidget {
  const _AgendaView();

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AgendaController>();
    final theme = Theme.of(context);

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.only(top: 30),
        child: Column(
          children: [
            _buildSearchHeader(context, controller),
            Expanded(
              child: Obx(() {
                if (controller.agendas.isEmpty) {
                  return _buildEmptyState(theme);
                }

                final grouped = controller.groupedAgendas;
                final sortedKeys = grouped.keys.toList()..sort();

                return ListView.builder(
                  padding: const EdgeInsets.only(
                    top: 12,
                    left: 16,
                    right: 16,
                    bottom: 80,
                  ),
                  itemCount: sortedKeys.length,
                  itemBuilder: (context, index) {
                    final dateKey = sortedKeys[index];
                    final items = grouped[dateKey]!;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 8,
                          ),
                          child: Text(
                            controller.formatDate(dateKey),
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ),
                        ...items
                            .map(
                              (agenda) => _buildAgendaCard(
                                context,
                                controller,
                                agenda,
                                theme,
                              ),
                            )
                            .toList(),
                      ],
                    );
                  },
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchHeader(BuildContext context, AgendaController controller) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Obx(() {
        final isExpanded = controller.isSearchExpanded.value;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          height: 48,
          decoration: BoxDecoration(
            color: Theme.of(
              context,
            ).colorScheme.surfaceContainerHighest.withOpacity(0.5),
            borderRadius: BorderRadius.circular(24),
          ),
          child: isExpanded
              ? TextField(
                  controller: controller.searchController,
                  onChanged: controller.onSearchChanged,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: 'search_hint'.tr,
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        controller.clearSearch();
                        controller.isSearchExpanded.value = false;
                      },
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    enabledBorder: InputBorder.none,
                  ),
                )
              : InkWell(
                  onTap: () => controller.isSearchExpanded.value = true,
                  borderRadius: BorderRadius.circular(24),
                  child: Row(
                    children: [
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Icon(Icons.search_rounded),
                      ),
                      Text(
                        'search_hint'.tr,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),
                ),
        );
      }),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.event_note_outlined,
            size: 80,
            color: theme.colorScheme.primary.withOpacity(0.2),
          ),
          const SizedBox(height: 16),
          Text(
            'no_agendas'.tr,
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.5),
            ),
          ),
          const SizedBox(height: 8),
          Text('add_agenda_hint'.tr),
        ],
      ),
    );
  }

  Widget _buildAgendaCard(
    BuildContext context,
    AgendaController controller,
    Map<String, dynamic> agenda,
    ThemeData theme,
  ) {
    final dateString = agenda['dateTime'] as String;
    final bool isUpcoming = controller.isUpcoming(dateString);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.dividerColor.withOpacity(0.05)),
      ),
      child: InkWell(
        onTap: () {
          // Open ScheduleResult for existing agenda
          Get.toNamed('/schedule-result', arguments: {'agenda': agenda});
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isUpcoming
                      ? theme.colorScheme.primaryContainer
                      : theme.colorScheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      DateFormat('dd').format(DateTime.parse(dateString)),
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: isUpcoming
                            ? theme.colorScheme.onPrimaryContainer
                            : theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      DateFormat('MMM').format(DateTime.parse(dateString)),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isUpcoming
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outline,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      agenda['title'] as String,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.access_time_rounded,
                          size: 14,
                          color: theme.colorScheme.outline,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          controller.formatTime(dateString),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.outline,
                          ),
                        ),
                      ],
                    ),
                    if ((agenda['description'] as String?)?.isNotEmpty ==
                        true) ...[
                      const SizedBox(height: 8),
                      Text(
                        agenda['description'] as String,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        agenda['category'] as String? ?? 'Task',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert, color: theme.colorScheme.onSurfaceVariant),
                onSelected: (value) {
                  if (value == 'edit') {
                    controller.showEditAgendaSheet(context, agenda);
                  } else if (value == 'delete') {
                    controller.deleteAgenda(agenda['id'].toString());
                  }
                },
                itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(
                    value: 'edit',
                    child: Row(
                      children: [
                        const Icon(Icons.edit_rounded, size: 20, color: Colors.blue),
                        const SizedBox(width: 8),
                        Text('edit_agenda'.tr),
                      ],
                    ),
                  ),
                  PopupMenuItem<String>(
                    value: 'delete',
                    child: Row(
                      children: [
                        const Icon(Icons.delete_outline_rounded, size: 20, color: Colors.red),
                        const SizedBox(width: 8),
                        Text('delete'.tr, style: const TextStyle(color: Colors.red)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AgendaFormSheet extends StatelessWidget {
  final bool isEdit;
  const _AgendaFormSheet({required this.isEdit});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AgendaController>();
    final theme = Theme.of(context);

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 20,
        right: 20,
        top: 20,
      ),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.dividerColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              isEdit ? 'edit_agenda'.tr : 'add_new_agenda'.tr,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: controller.titleController,
              decoration: InputDecoration(
                labelText: 'title'.tr,
                hintText: 'What needs to be done?',
              ),
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller.descriptionController,
              decoration: InputDecoration(
                labelText: 'description'.tr,
                hintText: 'Add some details...',
              ),
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 16),
            Text('category'.tr, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Obx(
              () => Wrap(
                spacing: 8,
                children: controller.categories.map((cat) {
                  final isSelected = controller.selectedCategory.value == cat;
                  return ChoiceChip(
                    label: Text(cat == 'Others' ? 'others'.tr : cat == 'Project' ? 'projects'.tr : cat == 'Vacation' ? 'vacation'.tr : cat == 'Meeting' ? 'meeting'.tr : cat == 'Task' ? 'task'.tr : cat),
                    selected: isSelected,
                    onSelected: (selected) {
                      if (selected) controller.selectedCategory.value = cat;
                    },
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => controller.pickDate(context),
                    icon: const Icon(Icons.calendar_today_rounded, size: 18),
                    label: Obx(
                      () => Text(
                        DateFormat(
                          'dd MMM yy',
                        ).format(controller.selectedDate.value),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => controller.pickTime(context),
                    icon: const Icon(Icons.access_time_rounded, size: 18),
                    label: Obx(
                      () => Text(controller.selectedTime.value.format(context)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: controller.saveAgenda,
                child: Text(isEdit ? 'Update Agenda' : 'Save Agenda'),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
