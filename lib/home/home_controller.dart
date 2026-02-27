import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../agenda/agenda_controller.dart';
import '../mediator/i_mediator.dart';
import '../profile/profile_controller.dart';
import '../summary/summary_controller.dart';
import 'dashboard_view.dart';

class HomeController extends GetxController {
  final IMediator _mediator;

  HomeController(this._mediator);

  final RxInt currentIndex = 0.obs;

  // Dashboard category and date filtering
  final RxString selectedDashboardCategory = 'All'.obs;
  final RxString overviewFilter = 'This Week'.obs;
  final RxString projectsFilter = 'All Time'.obs;

  final List<String> dateFilters = [
    'Today',
    'This Week',
    'This Month',
    'All Time',
  ];
  final List<String> dashboardCategories = [
    'All',
    'Project',
    'Vacation',
    'Meeting',
    'Task',
    'Others',
  ];

  final List<Widget> pages = [
    const DashboardView(),
    SummaryController.build(),
    const SizedBox.shrink(), // Add button is intercepted
    ProfileController.build(),
    AgendaController.build(),
  ];

  void changeTab(int index) {
    if (index == 2) {
      Get.find<AgendaController>().showAddAgendaSheet(Get.context!);
      return;
    }
    currentIndex.value = index;
  }

  // Filter logic helper for agendas
  List<Map<String, dynamic>> filterAgendasByDate(List<Map<String, dynamic>> agendas, String filterType) {
    if (filterType == 'All Time') return agendas;
    
    final now = DateTime.now();
    return agendas.where((a) {
      final date = DateTime.parse(a['dateTime'] as String);
      
      if (filterType == 'Today') {
        return date.year == now.year && date.month == now.month && date.day == now.day;
      } else if (filterType == 'This Week') {
        // Simple logic: within the last 7 days to next 7 days, or strictly current ISO week depending on preference.
        // Let's use a 7-day window from start of week for simplicity:
        final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
        final endOfWeek = startOfWeek.add(const Duration(days: 6, hours: 23, minutes: 59));
        return date.isAfter(startOfWeek.subtract(const Duration(days: 1))) && date.isBefore(endOfWeek.add(const Duration(days: 1)));
      } else if (filterType == 'This Month') {
        return date.year == now.year && date.month == now.month;
      }
      return true;
    }).toList();
  }

  static Widget build() => const _HomeView();
  static Bindings bindings(IMediator mediator) => BindingsBuilder(() {
    Get.lazyPut(() => HomeController(mediator));
    AgendaController.bindings(mediator).dependencies();
    SummaryController.bindings(mediator).dependencies();
    ProfileController.bindings(mediator).dependencies();
  });
}

class _HomeView extends StatelessWidget {
  const _HomeView();

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<HomeController>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      extendBody:
          true, // Needed for floating bottom nav over content background
      body: Obx(
        () => IndexedStack(
          index: controller.currentIndex.value,
          children: controller.pages,
        ),
      ),
      bottomNavigationBar: _buildCustomBottomBar(theme, isDark, controller),
    );
  }

  Widget _buildCustomBottomBar(
    ThemeData theme,
    bool isDark,
    HomeController controller,
  ) {
    return Container(
      margin: const EdgeInsets.only(left: 24, right: 24, bottom: 24),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF161B22) : Colors.white,
        borderRadius: BorderRadius.circular(40),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Obx(
        () => Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(Icons.home_filled, 0, controller, isDark),
            _buildNavItem(
              Icons.chat_bubble_outline_rounded,
              1,
              controller,
              isDark,
            ),
            _buildAddAction(controller, isDark),
            _buildNavItem(Icons.calendar_month_outlined, 4, controller, isDark),
            _buildNavItem(Icons.person_outline_rounded, 3, controller, isDark),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(
    IconData icon,
    int index,
    HomeController controller,
    bool isDark,
  ) {
    final isSelected = controller.currentIndex.value == index;
    final selectedColor = const Color(0xFF667EEA);
    final unselectedColor = isDark ? Colors.white30 : Colors.black38;

    return GestureDetector(
      onTap: () => controller.changeTab(index),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? selectedColor.withOpacity(0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(
          icon,
          color: isSelected ? selectedColor : unselectedColor,
          size: 26,
        ),
      ),
    );
  }

  Widget _buildAddAction(HomeController controller, bool isDark) {
    return GestureDetector(
      onTap: () => controller.changeTab(2),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? Colors.white : Colors.black,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Icon(
          Icons.add,
          color: isDark ? Colors.black : Colors.white,
          size: 30,
        ),
      ),
    );
  }
}
