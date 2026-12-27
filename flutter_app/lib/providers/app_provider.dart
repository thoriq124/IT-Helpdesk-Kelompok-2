import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../repositories/helpdesk_repository.dart';
import '../services/api_service.dart';

class AppProvider extends ChangeNotifier {
  static const _kTokenKey = 'auth_token_v1';
  static const _kOnboardingKey = 'has_seen_onboarding_v1';

  final ApiService apiService;
  late final HelpdeskRepository repository;

  bool initialized = false;
  bool hasSeenOnboarding = false;
  bool loadingDashboard = false;
  String? dashboardError;

  AppUser? currentUser;
  List<TicketItem> tickets = [];
  List<TicketItem> workHistory = [];
  List<TransferRequestItem> pendingTransfers = [];
  Map<String, int> counts = {};
  int unreadNotifications = 0;

  List<CategoryOption> categories = [];
  List<DeviceOption> devices = [];
  List<TechnicianOption> technicians = [];

  Timer? _syncTimer;

  AppProvider({ApiService? api}) : apiService = api ?? ApiService() {
    repository = HelpdeskRepository(apiService);
  }

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    hasSeenOnboarding = prefs.getBool(_kOnboardingKey) ?? false;
    final savedToken = prefs.getString(_kTokenKey);

    if (savedToken != null && savedToken.isNotEmpty) {
      apiService.setToken(savedToken);
      try {
        currentUser = await repository.fetchMe();
        await refreshDashboard();
        _startAutoSync();
      } catch (e) {
        apiService.setToken(null);
        if (e is ApiException && e.statusCode == 401)
          await prefs.remove(_kTokenKey);
        currentUser = null;
      }
    }

    initialized = true;
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    hasSeenOnboarding = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kOnboardingKey, true);
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    final result = await repository.login(email, password);
    currentUser = result.user;
    hasSeenOnboarding = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTokenKey, result.token);
    await prefs.setBool(_kOnboardingKey, true);
    await refreshDashboard();
    _startAutoSync();
    notifyListeners();
  }

  Future<void> logout() async {
    _stopAutoSync();
    await repository.logout();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kTokenKey);
    currentUser = null;
    categories = [];
    devices = [];
    technicians = [];
    tickets = [];
    workHistory = [];
    pendingTransfers = [];
    counts = {};
    unreadNotifications = 0;
    dashboardError = null;
    notifyListeners();
  }

  Future<void> refreshDashboard({bool silent = false}) async {
    if (currentUser == null) return;
    if (!silent) {
      loadingDashboard = true;
      dashboardError = null;
      notifyListeners();
    }
    try {
      final owner = currentUser!.id;
      final data = await repository.fetchDashboard();
      if (currentUser?.id != owner) return;
      currentUser = AppUser.fromJson(data['user'] as Map<String, dynamic>);
      final rawCounts = (data['counts'] as Map<String, dynamic>?) ?? {};
      counts = rawCounts.map((k, v) => MapEntry(k, (v as num).toInt()));
      unreadNotifications =
          (data['unread_notifications'] as num?)?.toInt() ?? 0;
      tickets = ((data['tickets'] as List?) ?? [])
          .map((e) => TicketItem.fromJson(e as Map<String, dynamic>))
          .toList();
      if (currentUser!.role == 'teknisi') {
        final history = await repository.fetchTickets(scope: 'history');
        if (currentUser?.id != owner) return;
        workHistory = history;
      }
      pendingTransfers = ((data['pending_transfers'] as List?) ?? [])
          .map((e) => TransferRequestItem.fromJson(e as Map<String, dynamic>))
          .toList();
      dashboardError = null;

      if (categories.isEmpty) {
        final meta = await repository.fetchMetaOptions();
        categories = meta.categories;
        devices = meta.devices;
        technicians = meta.technicians;
      }
    } catch (e) {
      if (!silent) {
        dashboardError = e.toString();
      }
    } finally {
      loadingDashboard = false;
      notifyListeners();
    }
  }

  Future<void> refreshMetaOptions() async {
    final meta = await repository.fetchMetaOptions();
    categories = meta.categories;
    devices = meta.devices;
    technicians = meta.technicians;
    notifyListeners();
  }

  Future<void> updateProfile({
    required String name,
    required String department,
    required String phone,
    String? specialization,
    File? newAvatarFile,
    bool removeAvatar = false,
  }) async {
    AppUser updated = await repository.updateProfile(
      name: name,
      department: department,
      phone: phone,
      specialization: specialization,
    );
    if (removeAvatar) {
      updated = await repository.deleteAvatar();
    } else if (newAvatarFile != null) {
      updated = await repository.uploadAvatar(newAvatarFile);
    }
    currentUser = updated;
    notifyListeners();
  }

  void _startAutoSync() {
    _stopAutoSync();
    _syncTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      refreshDashboard(silent: true);
    });
  }

  void _stopAutoSync() {
    _syncTimer?.cancel();
    _syncTimer = null;
  }

  @override
  void dispose() {
    _stopAutoSync();
    super.dispose();
  }
}
