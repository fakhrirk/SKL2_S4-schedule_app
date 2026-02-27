import 'dart:developer' show log;
import 'package:get/get.dart';
import 'package:lite_storage/lite_storage.dart';

import '../auth/auth_controller.dart';
import '../auth/login_view.dart';
import '../auth/signup_view.dart';
import '../home/home_controller.dart';
import '../schedule_result/schedule_result_controller.dart';
import '../splash/splash_controller.dart';
import 'i_mediator.dart';
import 'i_mediator_data.dart';

class Mediator implements IMediator {
  static late Mediator instance;

  @override
  IMediatorData get data => MediatorData();

  @override
  Future<void> navigateTo(String routeName, {Object? arguments}) async {
    log('Mediator: navigateTo -> $routeName');
    if (routeName == SplashController.goToHome || routeName == AuthController.goToHome) {
      log('Mediator: Navigating to HOME via Get.offAllNamed');
      await Get.offAllNamed(_home);
      return;
    }
    if (routeName == SplashController.goToLogin || routeName == AuthController.goToLogin) {
      log('Mediator: Navigating to LOGIN via Get.offAllNamed');
      await Get.offAllNamed(_login);
      return;
    }
    if (routeName == AuthController.goToSignUp) {
      log('Mediator: Navigating to SIGNUP via Get.toNamed');
      await Get.toNamed(_signup);
      return;
    }
    log('Mediator: route NOT handled -> $routeName');
  }

  static String get title => 'Schedule App';
  static String get initialRoute => _splash;
  static List<GetPage<dynamic>> get getPages => [
    GetPage(name: _splash, page: () => SplashController.build(), binding: SplashController.bindings(instance)),
    GetPage(name: _home, page: () => HomeController.build(), binding: HomeController.bindings(instance)),
    GetPage(name: _login, page: () => const LoginView(), binding: AuthController.bindings(instance)),
    GetPage(name: _signup, page: () => const SignUpView(), binding: AuthController.bindings(instance)),
    GetPage(name: _scheduleResult, page: () => ScheduleResultController.build(), binding: BindingsBuilder(() => Get.lazyPut(() => ScheduleResultController(instance)))),
  ];

  static const String _splash = '/splash';
  static const String _home = '/home';
  static const String _login = '/login';
  static const String _signup = '/signup';
  static const String _scheduleResult = '/schedule-result';
  static const String goToScheduleResult = _scheduleResult;
}

class MediatorData implements IMediatorData {
  static List<Map<String, dynamic>> _getInitialList(String key) {
    try {
      final data = LiteStorage.read(key);
      if (data != null && data is List) {
        return List<Map<String, dynamic>>.from(data.whereType<Map>());
      }
    } catch (e) {
      log('MediatorData: Error reading $key from storage: $e');
    }
    return <Map<String, dynamic>>[];
  }

  final _agendaItems = _getInitialList('agendas');
  final _summaryItems = _getInitialList('summaries');

  @override
  List<Map<String, dynamic>> get agendaItems => _agendaItems;

  @override
  void addAgendaItem(Map<String, dynamic> item) {
    _agendaItems.add(item);
    LiteStorage.write('agendas', _agendaItems);
  }

  @override
  void updateAgendaItem(Map<String, dynamic> item) {
    int index = _agendaItems.indexWhere((element) => element['id'].toString() == item['id'].toString());
    if (index != -1) {
      _agendaItems[index] = item;
      LiteStorage.write('agendas', _agendaItems);
    }
  }

  @override
  void removeAgendaItem(int id) {
    _agendaItems.removeWhere((item) => item['id'].toString() == id.toString());
    LiteStorage.write('agendas', _agendaItems);
  }

  @override
  List<Map<String, dynamic>> get summaryItems => _summaryItems;

  @override
  void addSummaryItem(Map<String, dynamic> item) {
    _summaryItems.add(item);
    LiteStorage.write('summaries', _summaryItems);
  }

  @override
  void updateSummaryItem(Map<String, dynamic> item) {
    int index = _summaryItems.indexWhere((element) => element['id'].toString() == item['id'].toString());
    if (index != -1) {
      _summaryItems[index] = item;
      LiteStorage.write('summaries', _summaryItems);
    }
  }

  @override
  void clear() {
    _agendaItems.clear();
    _summaryItems.clear();
    LiteStorage.remove('agendas');
    LiteStorage.remove('summaries');
  }
}
