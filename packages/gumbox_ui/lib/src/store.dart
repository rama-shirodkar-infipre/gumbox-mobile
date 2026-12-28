import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'api_client.dart';
import 'copy.dart';
import 'models.dart';

part 'store_auth.dart';
part 'store_bookings.dart';
part 'store_vendor.dart';
part 'store_seed.dart';
/// Holds app state for both Customer and Vendor apps.
/// Supports Live API mode (against `C:\wamp64\www\gumbox-be`) and Demo mode
/// (seeded identically to `Gumbox_UI_Source`).
class GumboxStore extends ChangeNotifier {
  GumboxStore({
    required this.isVendor,
    GumboxApiClient? apiClient,
  }) : api = apiClient ?? GumboxApiClient() {
    _seedDemoData();
  }

  final bool isVendor;
  final GumboxApiClient api;

  bool isLiveApi = false;
  bool isAuthenticated = false;
  bool isLoading = false;
  String? noticeMessage;
  Timer? _noticeTimer;

  // Navigation state
  int tabIndex = 0;
  String? vendorSubPage; // null | services | earnings | subscriptions | application | register
  bool showCustomerRegister = false;
  bool showVendorRegister = false;
  bool vendorResubmitting = false;

  // Filters
  String selectedCityName = 'Goa';
  String selectedCategory = 'all';
  String searchQuery = '';
  String bookingStatusFilter = 'active'; // active | past | all
  int serviceLimit = 3;
  int bookingLimit = 3;

  // Master data
  List<PilotCity> cities = [];
  List<ServiceArea> areas = [];
  List<ServiceItem> services = [];
  Map<String, Map<String, List<int>>> vendorPlanPrices = {};
  Map<int, int> customerPlusPrices = {1: 149, 12: 799};
  List<PlanPriceOption> apiPlans = [];

  // Active accounts
  CustomerProfile? currentCustomer;
  List<CustomerProfile> customers = [];
  List<CustomerAddress> addresses = [];
  List<VendorProfile> vendors = [];
  String currentVendorId = 'coastal';

  // Operational records
  List<BookingRecord> bookings = [];
  List<VendorRateRequest> rateRequests = [];
  List<VendorEarningRow> vendorEarnings = [];
  List<SubscriptionRecord> subscriptions = [];
  List<NotificationItem> notifications = [];
  int _nextBookingNum = 1056;
  int _nextAddressId = 10;

  VendorProfile get activeVendor =>
      vendors.firstWhere(
        (v) => v.id == currentVendorId,
        orElse: () => vendors.first,
      );

  PilotCity get activeCity => cities.firstWhere(
        (c) => c.name == selectedCityName,
        orElse: () => cities.first,
      );

  List<ServiceArea> areasForCity(String cityName) {
    final city = cities.firstWhere(
      (c) => c.name == cityName,
      orElse: () => cities.first,
    );
    return areas.where((a) => a.cityId == city.id && a.active).toList();
  }

  String areaLabelById(int areaId) {
    final found = areas.where((a) => a.id == areaId).firstOrNull;
    return found?.label ?? 'Area unavailable';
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

  List<BookingRecord> get customerBookings => bookings
      .where((b) => currentCustomer == null || b.customerId == currentCustomer!.id)
      .toList();

  List<BookingRecord> get vendorJobs => bookings
      .where((b) =>
          b.vendorId == activeVendor.id &&
          const [
            'CONFIRMED',
            'EN_ROUTE',
            'IN_PROGRESS',
            'COMPLETED',
            'CANCELLED',
            'NO_SHOW',
          ].contains(b.status))
      .toList();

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
    if (vendorSubPage != null) {
      return 'vendor/$vendorSubPage';
    }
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

  void clearNotice() {
    _noticeTimer?.cancel();
    noticeMessage = null;
    notifyListeners();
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
  }

  void closeCustomerRegister() {
    showCustomerRegister = false;
    notifyListeners();
  }

  void openVendorRegister({bool resubmit = false}) {
    showVendorRegister = true;
    vendorResubmitting = resubmit;
    notifyListeners();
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

  void switchDemoVendor(String vendorId) {
    currentVendorId = vendorId;
    notifyListeners();
  }

  void _emit() => notifyListeners();

  @override
  void dispose() {
    _noticeTimer?.cancel();
    super.dispose();
  }
}
