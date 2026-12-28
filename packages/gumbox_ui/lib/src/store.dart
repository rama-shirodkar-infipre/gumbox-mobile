import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'api_client.dart';
import 'copy.dart';
import 'models.dart';
import 'token_storage.dart';

part 'store_auth.dart';
part 'store_bookings.dart';
part 'store_vendor.dart';

/// Live API state store for both Customer and Vendor apps.
class GumboxStore extends ChangeNotifier {
  GumboxStore({
    required this.isVendor,
    GumboxApiClient? apiClient,
    GumboxTokenStorage? tokenStorage,
  })  : api = apiClient ?? GumboxApiClient(),
        _tokenStorage = tokenStorage ?? GumboxTokenStorage(isVendor: isVendor) {
    api.onUnauthorized = handleUnauthorized;
  }

  final bool isVendor;
  final GumboxApiClient api;
  final GumboxTokenStorage _tokenStorage;

  bool isAuthenticated = false;
  bool isLoading = false;
  bool isRestoringSession = false;
  bool catalogueLoaded = false;
  String? lastError;
  String? noticeMessage;
  Timer? _noticeTimer;

  // Navigation state
  int tabIndex = 0;
  String? vendorSubPage; // null | services | earnings | subscriptions | application
  bool showCustomerRegister = false;
  bool showVendorRegister = false;
  bool vendorResubmitting = false;

  // Filters
  String selectedCityName = '';
  String selectedCategory = 'all';
  String searchQuery = '';
  String bookingStatusFilter = 'active'; // active | past | all
  int serviceLimit = 3;
  int bookingLimit = 3;

  // Master data (loaded from backend API)
  List<PilotCity> cities = [];
  List<ServiceArea> areas = [];
  List<ServiceItem> services = [];
  List<PlanPriceOption> apiPlans = [];

  // Active accounts (loaded from backend API)
  CustomerProfile? currentCustomer;
  List<CustomerAddress> addresses = [];
  List<VendorProfile> vendors = [];
  String currentVendorId = '';

  // Operational records (loaded from backend API)
  List<BookingRecord> bookings = [];
  List<VendorRateRequest> rateRequests = [];
  List<VendorEarningRow> vendorEarnings = [];
  List<SubscriptionRecord> subscriptions = [];
  List<NotificationItem> notifications = [];

  VendorProfile? get activeVendor => vendors.isEmpty
      ? null
      : vendors.firstWhere(
          (v) => v.id == currentVendorId,
          orElse: () => vendors.first,
        );

  PilotCity? get activeCity => cities.isEmpty
      ? null
      : cities.firstWhere(
          (c) => c.name == selectedCityName,
          orElse: () => cities.first,
        );

  List<ServiceArea> areasForCity(String cityName) {
    final city = cities.where((c) => c.name == cityName).firstOrNull;
    if (city == null) return const [];
    return areas.where((a) => a.cityId == city.id && a.active).toList();
  }

  String areaLabelById(int areaId) {
    final found = areas.where((a) => a.id == areaId).firstOrNull;
    return found?.label ?? 'Area unavailable';
  }

  Map<int, int> get customerPlusPrices {
    final map = <int, int>{};
    for (final p in apiPlans) {
      if (p.planCode == 'CUSTOMER_PLUS') {
        map[p.termMonths] = p.netInr;
      }
    }
    return map;
  }

  Map<String, List<int>> vendorPricingForType(String vendorType) {
    final prefix = vendorType == 'AGENCY' ? 'AGENCY_' : 'PRO_';
    final result = <String, List<int>>{};
    for (final tier in ['REGULAR', 'PREMIUM']) {
      final code = '$prefix$tier';
      final label = tier == 'PREMIUM' ? 'Premium' : 'Regular';
      final prices = <int>[];
      for (final months in [1, 3, 12]) {
        final match = apiPlans
            .where((p) => p.planCode == code && p.termMonths == months)
            .firstOrNull;
        if (match != null) prices.add(match.netInr);
      }
      if (prices.isNotEmpty) {
        result[label] = prices;
      }
    }
    return result;
  }

  List<ServiceItem> get activeCategories {
    final seen = <String>{};
    final result = <ServiceItem>[];
    for (final s in services.where((s) => s.active)) {
      if (seen.add(s.category)) result.add(s);
    }
    return result;
  }

  List<ServiceItem> get filteredServices {
    final q = searchQuery.trim().toLowerCase();
    return services.where((s) {
      if (!s.active) return false;
      if (q.isEmpty) {
        return selectedCategory == 'all' || s.category == selectedCategory;
      }
      return s.name.toLowerCase().contains(q) ||
          s.category.toLowerCase().contains(q) ||
          s.description.toLowerCase().contains(q);
    }).toList();
  }

  List<BookingRecord> get customerBookings => bookings;

  List<BookingRecord> get vendorJobs => bookings;

  List<BookingRecord> filterBookings(List<BookingRecord> source) {
    return source.where((b) {
      if (bookingStatusFilter == 'all') return true;
      if (bookingStatusFilter == 'active') {
        return const ['CONFIRMED', 'EN_ROUTE', 'IN_PROGRESS', 'UNMATCHED']
            .contains(b.status);
      }
      return const ['COMPLETED', 'REJECTED', 'CANCELLED', 'NO_SHOW']
          .contains(b.status);
    }).toList();
  }

  int get unreadNotificationCount =>
      notifications.where((n) => n.isUnread).length;

  String get currentHelpKey {
    if (!isAuthenticated) {
      if (showCustomerRegister) return 'customer/register';
      if (showVendorRegister) return 'vendor/register';
      return 'login';
    }
    if (!isVendor) {
      return switch (tabIndex) {
        0 => 'customer/home',
        1 => 'customer/bookings',
        2 => 'customer/plans',
        _ => 'customer/more',
      };
    }
    if (vendorSubPage != null) return 'vendor/$vendorSubPage';
    return switch (tabIndex) {
      0 => 'vendor/home',
      1 => 'vendor/jobs',
      2 => 'vendor/profile',
      _ => 'vendor/more',
    };
  }

  void showNotice(String message) {
    _noticeTimer?.cancel();
    noticeMessage = message;
    notifyListeners();
    _noticeTimer = Timer(const Duration(seconds: 5), () {
      noticeMessage = null;
      notifyListeners();
    });
  }

  void setTab(int index) {
    tabIndex = index;
    vendorSubPage = null;
    bookingLimit = 3;
    bookingStatusFilter = 'active';
    notifyListeners();
  }

  void openVendorSubPage(String? page) {
    vendorSubPage = page;
    notifyListeners();
  }

  void openCustomerRegister() {
    showCustomerRegister = true;
    notifyListeners();
    if (!catalogueLoaded) {
      loadPublicCatalogue();
    }
  }

  void closeCustomerRegister() {
    showCustomerRegister = false;
    notifyListeners();
  }

  void openVendorRegister({bool resubmit = false}) {
    showVendorRegister = true;
    vendorResubmitting = resubmit;
    notifyListeners();
    if (!catalogueLoaded) {
      loadPublicCatalogue();
    }
  }

  void closeVendorRegister() {
    showVendorRegister = false;
    vendorResubmitting = false;
    if (isAuthenticated) {
      tabIndex = 3;
      vendorSubPage = 'application';
    }
    notifyListeners();
  }

  void setCity(String cityName) {
    selectedCityName = cityName;
    serviceLimit = 3;
    notifyListeners();
  }

  void setCategory(String cat) {
    selectedCategory = selectedCategory == cat ? 'all' : cat;
    serviceLimit = 3;
    notifyListeners();
  }

  void showAllServices() {
    selectedCategory = 'all';
    searchQuery = '';
    serviceLimit = 3;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    searchQuery = query;
    serviceLimit = 3;
    notifyListeners();
  }

  void loadMoreServices() {
    serviceLimit += 3;
    notifyListeners();
  }

  void setBookingStatusFilter(String filter) {
    bookingStatusFilter = filter;
    bookingLimit = 3;
    notifyListeners();
  }

  void loadMoreBookings() {
    bookingLimit += 3;
    notifyListeners();
  }

  Future<void> selectVendor(String vendorId) async {
    currentVendorId = vendorId;
    notifyListeners();
    if (isAuthenticated) {
      await refreshVendorWorkspace();
      await refreshBookings();
    }
  }

  /// Handles Android hardware back navigation. Returns true if consumed internally.
  bool handleBackNavigation() {
    if (showCustomerRegister) {
      closeCustomerRegister();
      return true;
    }
    if (showVendorRegister) {
      closeVendorRegister();
      return true;
    }
    if (!isAuthenticated) {
      return false;
    }
    if (isVendor && vendorSubPage != null) {
      openVendorSubPage(null);
      return true;
    }
    if (tabIndex != 0) {
      setTab(0);
      return true;
    }
    return false;
  }

  void clearError() {
    lastError = null;
    notifyListeners();
  }

  Future<void> _completeMockPayment(
    String attemptId,
    String mockOutcome,
  ) async {
    if (mockOutcome == 'FAIL') {
      await api.mockFailPayment(attemptId);
    } else if (mockOutcome == 'CANCEL') {
      await api.mockCancelPayment(attemptId);
    } else {
      await api.mockCapturePayment(attemptId);
    }
  }

  String _mockOutcomeNotice(String mockOutcome, String successMessage) =>
      switch (mockOutcome) {
        'FAIL' => 'Payment failed (simulated). You can retry anytime.',
        'CANCEL' => 'Payment cancelled (simulated). You can retry anytime.',
        _ => successMessage,
      };

  void _emit() => notifyListeners();

  @override
  void dispose() {
    _noticeTimer?.cancel();
    super.dispose();
  }
}
