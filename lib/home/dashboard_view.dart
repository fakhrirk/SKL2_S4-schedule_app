import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'home_controller.dart';
import '../agenda/agenda_controller.dart';
import '../mediator/mediator.dart'; // To get data if needed
import 'package:intl/intl.dart';

class DashboardView extends GetView<HomeController> {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(isDark),
            const SizedBox(height: 32),
            _buildOverviewSection(isDark),
            const SizedBox(height: 32),
            _buildProjectsSection(isDark),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(bool isDark) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      builder: (context, snapshot) {
        final user = snapshot.data ?? FirebaseAuth.instance.currentUser;
        final userName = user?.displayName;
        final displayStr = (userName != null && userName.trim().isNotEmpty) ? userName : 'User';
        final photoUrl = user?.photoURL;

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
                  child: photoUrl == null ? const Icon(Icons.person) : null,
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'hello'.tr,
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark ? Colors.white54 : Colors.black54,
                      ),
                    ),
                    Text(
                      displayStr,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            // Notification icon removed as requested
          ],
        );
      },
    );
  }

  Widget _buildOverviewSection(bool isDark) {
    final agendaController = Get.find<AgendaController>();

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'overview'.tr,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            Obx(() {
              final homeController = Get.find<HomeController>();
              return PopupMenuButton<String>(
                offset: const Offset(0, 40),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                onSelected: (value) => homeController.overviewFilter.value = value,
                itemBuilder: (context) => homeController.dateFilters
                    .map((filter) => PopupMenuItem(
                          value: filter,
                          child: Text(filter, style: TextStyle(
                            color: homeController.overviewFilter.value == filter ? const Color(0xFF667EEA) : null,
                            fontWeight: homeController.overviewFilter.value == filter ? FontWeight.bold : null,
                          )),
                        ))
                    .toList(),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    border: Border.all(color: isDark ? Colors.white12 : Colors.black12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Text(
                        homeController.overviewFilter.value,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.white70 : Colors.black87,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.keyboard_arrow_down, size: 16, color: isDark ? Colors.white70 : Colors.black87),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
        const SizedBox(height: 16),
        Obx(() {
          final homeController = Get.find<HomeController>();
          final allAgendas = agendaController.agendas;
          final filteredAgendas = homeController.filterAgendasByDate(allAgendas, homeController.overviewFilter.value);
          final now = DateTime.now();
          
          final todayCount = filteredAgendas.where((a) {
            final date = DateTime.parse(a['dateTime'] as String);
            return date.year == now.year && date.month == now.month && date.day == now.day;
          }).length;
          
          final scheduleCount = filteredAgendas.where((a) {
            final date = DateTime.parse(a['dateTime'] as String);
            return date.isAfter(now);
          }).length;
          
          final projectsCount = filteredAgendas.where((a) => a['category'] == 'Project').length;
          final allTaskCount = filteredAgendas.length;

          return GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.5,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            children: [
              _buildStatCard(
                  title: 'today'.tr,
                  count: '$todayCount',
                  color: const Color(0xFFEBEBFF),
                  textColor: const Color(0xFF4A4A8A),
                  iconData: Icons.trending_up), 
              _buildStatCard(
                  title: 'schedule'.tr,
                  count: '$scheduleCount',
                  color: const Color(0xFFFFF0E5),
                  textColor: const Color(0xFF8A5A4A),
                  iconData: Icons.show_chart),
              _buildStatCard(
                  title: 'projects'.tr,
                  count: '$projectsCount',
                  color: const Color(0xFFE5F5FF),
                  textColor: const Color(0xFF4A7A8A),
                  iconData: Icons.multiline_chart),
              _buildStatCard(
                  title: 'all_tasks'.tr,
                  count: '$allTaskCount',
                  color: const Color(0xFFE5FFE5),
                  textColor: const Color(0xFF4A8A4A),
                  iconData: Icons.ssid_chart),
            ],
          );
        }),
      ],
    );
  }

  Widget _buildStatCard({
    required String title,
    required String count,
    required Color color,
    required Color textColor,
    required IconData iconData,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        color: color,
        child: Stack(
          children: [
            Positioned(
              right: -10,
              top: 10,
              child: Icon(
                iconData,
                size: 56,
                color: textColor.withOpacity(0.5),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    count,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: textColor.withOpacity(0.8),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProjectsSection(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'projects'.tr,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            Obx(() {
              final homeController = Get.find<HomeController>();
              return PopupMenuButton<String>(
                offset: const Offset(0, 40),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                onSelected: (value) => homeController.projectsFilter.value = value,
                itemBuilder: (context) => homeController.dateFilters
                    .map((filter) => PopupMenuItem(
                          value: filter,
                          child: Text(filter, style: TextStyle(
                            color: homeController.projectsFilter.value == filter ? const Color(0xFF667EEA) : null,
                            fontWeight: homeController.projectsFilter.value == filter ? FontWeight.bold : null,
                          )),
                        ))
                    .toList(),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    border: Border.all(color: isDark ? Colors.white12 : Colors.black12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Text(
                        homeController.projectsFilter.value,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.white70 : Colors.black87,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.keyboard_arrow_down, size: 16, color: isDark ? Colors.white70 : Colors.black87),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
        const SizedBox(height: 16),
        // Tabs
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Obx(() => Row(
            children: controller.dashboardCategories.map((cat) {
              final isSelected = controller.selectedDashboardCategory.value == cat;
              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: _buildTabButton(cat, isSelected, isDark, controller),
              );
            }).toList(),
          )),
        ),
        const SizedBox(height: 24),
        // Project Cards List
        Obx(() {
          final homeController = Get.find<HomeController>();
          final agendaController = Get.find<AgendaController>();
          final allAgendas = agendaController.agendas;
          final dateFilteredAgendas = homeController.filterAgendasByDate(allAgendas, homeController.projectsFilter.value);
          final selectedCategory = homeController.selectedDashboardCategory.value;
          
          final filteredAgendas = selectedCategory == 'All' 
              ? dateFilteredAgendas 
              : dateFilteredAgendas.where((a) => a['category'] == selectedCategory).toList();

          if (filteredAgendas.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Text(
                  'No items found in this category.',
                  style: TextStyle(color: isDark ? Colors.white54 : Colors.black54),
                ),
              ),
            );
          }

          return Column(
            children: filteredAgendas.map((agenda) => _buildProjectCard(agenda, isDark)).toList(),
          );
        }),
      ],
    );
  }

  Widget _buildTabButton(String title, bool isSelected, bool isDark, HomeController controller) {
    return GestureDetector(
      onTap: () => controller.selectedDashboardCategory.value = title,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected 
              ? (isDark ? Colors.white : Colors.black) 
              : (isDark ? const Color(0xFF161B22) : const Color(0xFFF5F5F5)),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(
          title == 'All' ? 'all'.tr : title == 'Project' ? 'projects'.tr : title == 'Vacation' ? 'vacation'.tr : title == 'Meeting' ? 'meeting'.tr : title == 'Task' ? 'task'.tr : title == 'Others' ? 'others'.tr : title,
          style: TextStyle(
            color: isSelected 
                ? (isDark ? Colors.black : Colors.white) 
                : (isDark ? Colors.white70 : Colors.black54),
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildProjectCard(Map<String, dynamic> agenda, bool isDark) {
    final title = agenda['title'] as String;
    final dateString = agenda['dateTime'] as String;
    final date = DateTime.parse(dateString);
    final formattedDate = DateFormat('dd MMM yyyy').format(date);
    final category = agenda['category'] as String? ?? 'Task';

    // Pick arbitrary colors for the category badge
    final colorMap = {
      'Project': Colors.purple,
      'Vacation': Colors.orange,
      'Meeting': Colors.blue,
      'Task': Colors.green,
    };
    final catColor = colorMap[category] ?? Colors.green;

    final agendaController = Get.find<AgendaController>();

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      child: InkWell(
        onTap: () {
          Get.toNamed('/schedule-result', arguments: {'agenda': agenda});
        },
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF161B22) : Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF2C2C3E) : const Color(0xFFF5F5F5),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_outlined, size: 14, color: Color(0xFF667EEA)),
                    const SizedBox(width: 6),
                    Text(
                      formattedDate,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white70 : Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert, color: isDark ? Colors.white54 : Colors.black54),
                onSelected: (value) {
                  if (value == 'edit') {
                    agendaController.showEditAgendaSheet(Get.context!, agenda);
                  } else if (value == 'delete') {
                    agendaController.deleteAgenda(agenda['id'].toString());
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
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildTaskIndicator(catColor, category, isDark),
            ],
          ),
        ],
      ),
    )));
  }

  Widget _buildTaskIndicator(Color color, String label, bool isDark) {
    return Row(
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: isDark ? Colors.white70 : Colors.black87,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
