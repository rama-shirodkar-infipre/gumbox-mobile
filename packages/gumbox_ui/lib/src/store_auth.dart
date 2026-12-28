part of 'store.dart';

extension GumboxStoreAuth on GumboxStore {
  Future<void> restoreSession() async {
    final savedToken = await _tokenStorage.read();
    if (savedToken == null || savedToken.isEmpty) return;
    isRestoringSession = true;
    api.token = savedToken;
    _emit();
    try {
      await hydrateFromApi();
      isAuthenticated = true;
      lastError = null;
    } on GumboxApiException catch (e) {
      if (e.statusCode == 401) {
        await handleUnauthorized();
      } else {
        lastError = e.message;
      }
    } finally {
      isRestoringSession = false;
      _emit();
    }
  }

  Future<void> handleUnauthorized() async {
    if (!isAuthenticated && api.token == null) return;
    api.token = null;
    await _tokenStorage.clear();
    isAuthenticated = false;
    showCustomerRegister = false;
    showVendorRegister = false;
    vendorSubPage = null;
    tabIndex = 0;
    currentCustomer = null;
    addresses = [];
    vendors = [];
    currentVendorId = '';
    bookings = [];
    rateRequests = [];
    vendorEarnings = [];
    subscriptions = [];
    notifications = [];
    apiPlans = [];
    _emit();
    showNotice('Session expired. Please sign in again.');
  }

  Future<void> loadPublicCatalogue() async {
    try {
      final apiCities = await api.fetchCities();
      cities = apiCities.map(PilotCity.fromJson).toList();
      final fetchedAreas = <ServiceArea>[];
      for (final city in cities) {
        final cityAreas = await api.fetchServiceAreas(city.id);
        fetchedAreas.addAll(cityAreas.map(ServiceArea.fromJson));
      }
      areas = fetchedAreas;
      if (selectedCityName.isEmpty && cities.isNotEmpty) {
        selectedCityName = cities.first.name;
      }

      final cats = await api.fetchCategories();
      final catMap = {
        for (final c in cats)
          (c['id'] as num).toInt(): (c['name'] ?? '').toString(),
      };
      final svcs = await api.fetchServices();
      services = svcs
          .map((raw) => ServiceItem.fromJson(
                raw,
                categoryName:
                    catMap[(raw['category_id'] as num?)?.toInt() ?? 0],
                fallbackRates: const {},
              ))
          .toList();
      catalogueLoaded = true;
      lastError = null;
      _emit();
    } on GumboxApiException catch (e) {
      lastError = e.message;
      showNotice(e.message);
      _emit();
    }
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    isLoading = true;
    lastError = null;
    _emit();
    try {
      final data = await api.login(
        email: email.trim(),
        password: password,
        deviceName: isVendor ? 'gumbox-vendor-mobile' : 'gumbox-customer-mobile',
      );
      final token = data['token']?.toString();
      if (token != null && token.isNotEmpty) {
        await _tokenStorage.write(token);
      }
      await hydrateFromApi();
      isAuthenticated = true;
      showCustomerRegister = false;
      showVendorRegister = false;
      tabIndex = 0;
      vendorSubPage = null;
      showNotice('Signed in.');
      return true;
    } on GumboxApiException catch (e) {
      lastError = e.message;
      showNotice(e.message);
      return false;
    } finally {
      isLoading = false;
      _emit();
    }
  }

  Future<bool> checkApiHealth() async {
    final ok = await api.healthCheck();
    showNotice(ok
        ? 'Connected to Gumbox API (${api.baseUrl}).'
        : 'API unreachable at ${api.baseUrl}.');
    return ok;
  }

  Future<bool> updateProfile({
    String? displayName,
    bool? notificationOptIn,
  }) async {
    try {
      final me = await api.updateMe(
        displayName: displayName,
        notificationOptIn: notificationOptIn,
      );
      if (!isVendor && currentCustomer != null) {
        final c = currentCustomer!;
        currentCustomer = CustomerProfile(
          id: c.id,
          name: (me['display_name'] ?? displayName ?? c.name).toString(),
          email: c.email,
          mobile: c.mobile,
          cityName: c.cityName,
          cityId: c.cityId,
          active: c.active,
          membershipEnd: c.membershipEnd,
          notificationOptIn: notificationOptIn ?? c.notificationOptIn,
        );
      } else if (isVendor && activeVendor != null && displayName != null) {
        activeVendor!.ownerName = displayName.trim();
      }
      _emit();
      showNotice('Profile updated.');
      return true;
    } on GumboxApiException catch (e) {
      showNotice(e.message);
      return false;
    }
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await api.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      showNotice('Password changed successfully.');
      return true;
    } on GumboxApiException catch (e) {
      showNotice(e.message);
      return false;
    }
  }

  Future<bool> requestPasswordReset(String email) async {
    isLoading = true;
    _emit();
    try {
      await api.forgotPassword(email);
      showNotice('If an eligible account exists, reset instructions were sent.');
      return true;
    } on GumboxApiException catch (e) {
      showNotice(e.message);
      return false;
    } finally {
      isLoading = false;
      _emit();
    }
  }

  Future<bool> confirmPasswordReset({
    required String email,
    required String resetToken,
    required String newPassword,
  }) async {
    isLoading = true;
    _emit();
    try {
      await api.resetPassword(
        email: email,
        resetToken: resetToken,
        newPassword: newPassword,
      );
      showNotice('Password reset successful. Sign in with your new password.');
      return true;
    } on GumboxApiException catch (e) {
      showNotice(e.message);
      return false;
    } finally {
      isLoading = false;
      _emit();
    }
  }

  Future<ServiceItem?> refreshServiceDetail(ServiceItem service) async {
    try {
      final raw = await api.fetchServiceDetail(service.id);
      final rates = Map<String, (int, int)>.from(service.ratesByCity);
      final regByCity = <String, int>{};
      final premByCity = <String, int>{};
      for (final p in ((raw['prices'] as List?) ?? []).cast<Map<String, dynamic>>()) {
        final city = (p['city'] ?? '').toString();
        final tier = (p['tier'] ?? '').toString().toUpperCase();
        final amt = (((p['amount_minor'] as num?) ?? 0) / 100).round();
        if (city.isEmpty) continue;
        if (tier == 'PREMIUM') {
          premByCity[city] = amt;
        } else {
          regByCity[city] = amt;
        }
      }
      for (final city in {...regByCity.keys, ...premByCity.keys}) {
        rates[city] = (regByCity[city] ?? 0, premByCity[city] ?? 0);
      }
      final updated = service.copyWith(
        bufferMinutes: (raw['buffer_minutes'] as num?)?.toInt() ??
            service.bufferMinutes,
        ratesByCity: rates,
      );
      final idx = services.indexWhere((s) => s.id == service.id);
      if (idx != -1) {
        services[idx] = updated;
        _emit();
      }
      return updated;
    } on GumboxApiException {
      return service;
    }
  }

  Future<bool> registerCustomerAccount({
    required String name,
    required String mobile,
    required String email,
    required String cityName,
    required String password,
  }) async {
    isLoading = true;
    _emit();
    try {
      final city = cities.firstWhere((c) => c.name == cityName);
      final mobileE164 =
          mobile.trim().startsWith('+91') ? mobile.trim() : '+91${mobile.trim()}';
      await api.registerCustomer(
        displayName: name.trim(),
        email: email.trim(),
        mobileE164: mobileE164,
        password: password,
        cityId: city.id,
      );
      return await signIn(email: email.trim(), password: password);
    } on GumboxApiException catch (e) {
      showNotice(e.message);
      return false;
    } finally {
      isLoading = false;
      _emit();
    }
  }

  Future<bool> registerVendorOwner({
    required String displayName,
    required String email,
    required String mobile,
    required String password,
  }) async {
    isLoading = true;
    _emit();
    try {
      final mobileE164 =
          mobile.trim().startsWith('+91') ? mobile.trim() : '+91${mobile.trim()}';
      await api.registerVendor(
        displayName: displayName.trim(),
        email: email.trim(),
        mobileE164: mobileE164,
        password: password,
      );
      return await signIn(email: email.trim(), password: password);
    } on GumboxApiException catch (e) {
      showNotice(e.message);
      return false;
    } finally {
      isLoading = false;
      _emit();
    }
  }

  Future<void> hydrateFromApi() async {
    final me = await api.fetchMe();
    await loadPublicCatalogue();

    if (!isVendor) {
      final addrRows = await api.fetchAddresses();
      addresses = addrRows.map(CustomerAddress.fromJson).toList();

      PilotCity? defaultCity;
      if (addresses.isNotEmpty) {
        final addrArea = areas
            .where((a) => a.id == addresses.first.areaId)
            .firstOrNull;
        if (addrArea != null) {
          defaultCity = cities
              .where((c) => c.id == addrArea.cityId)
              .firstOrNull;
        }
      }
      defaultCity ??= cities.isNotEmpty ? cities.first : null;

      currentCustomer = CustomerProfile(
        id: me['id'].toString(),
        name: (me['display_name'] ?? 'Customer').toString(),
        email: (me['email'] ?? '').toString(),
        mobile: (me['mobile'] ?? '').toString(),
        cityName: defaultCity?.name ?? '',
        cityId: defaultCity?.id,
      );
      if (defaultCity != null) {
        selectedCityName = defaultCity.name;
      }
      final planRows = await api.fetchPlans();
      apiPlans = planRows.map(PlanPriceOption.fromJson).toList();
    } else {
      final vRows = await api.fetchVendors();
      final mapped = <VendorProfile>[];
      for (final row in vRows) {
        final id = row['id'].toString();
        final detail = await api.fetchVendorDetail(id);
        final primaryAreaId = (detail['primary_area_id'] as num?)?.toInt() ??
            (areas.isNotEmpty ? areas.first.id : 0);
        final areaObj = areas.where((a) => a.id == primaryAreaId).firstOrNull;
        final cityObj =
            cities.where((c) => c.id == areaObj?.cityId).firstOrNull;
        mapped.add(VendorProfile(
          id: id,
          name: (detail['business_name'] ?? 'Vendor').toString(),
          cityName: cityObj?.name ?? selectedCityName,
          primaryAreaId: primaryAreaId,
          coverageAreaIds: ((detail['coverage_area_ids'] as List?) ?? [])
              .map((e) => (e as num).toInt())
              .toList(),
          serviceIds: ((detail['service_ids'] as List?) ?? [])
              .map((e) => (e as num).toInt())
              .toList(),
          tier: (detail['preferred_tier'] ?? 'REGULAR').toString(),
          vendorType: (detail['vendor_type'] ?? 'PROFESSIONAL').toString(),
          legalEntity: (detail['legal_entity'] ?? 'INDIVIDUAL').toString(),
          ownerName: (detail['owner_name'] ?? '').toString(),
          email: (me['email'] ?? '').toString(),
          mobile: (me['mobile'] ?? '').toString(),
          operatingAddress: (detail['operating_address'] ?? '').toString(),
          operatingPin: (detail['operating_pin'] ?? '').toString(),
          experienceYears: (detail['experience_years'] as num?)?.toInt() ?? 0,
          teamSize: (detail['team_size'] as num?)?.toInt() ?? 1,
          description: (detail['description'] ?? '').toString(),
          languages: (detail['languages'] ?? 'English').toString(),
          reviewStatus: (detail['review_status'] ?? 'DRAFT').toString(),
          applicationVersion:
              (detail['application_version'] as num?)?.toInt() ?? 1,
          isOnline: detail['is_online'] == true,
        ));
      }
      vendors = mapped;
      if (mapped.isNotEmpty) {
        if (!mapped.any((v) => v.id == currentVendorId)) {
          currentVendorId = mapped.first.id;
        }
        final planRows = await api.fetchPlans(vendorId: currentVendorId);
        apiPlans = planRows.map(PlanPriceOption.fromJson).toList();
        await refreshVendorWorkspace();
      }
    }

    await refreshBookings();
    await refreshNotifications();
    await refreshSubscriptions();
  }

  Future<void> refreshVendorWorkspace() async {
    final v = activeVendor;
    if (v == null) return;
    try {
      final cov = await api.fetchVendorCoverage(v.id);
      v.coverageAreaIds = ((cov['area_ids'] as List?) ?? [])
          .map((e) => (e as num).toInt())
          .toList();
      v.serviceIds = ((cov['service_ids'] as List?) ?? [])
          .map((e) => (e as num).toInt())
          .toList();
    } catch (_) {}
    try {
      final avail = await api.fetchVendorAvailability(v.id);
      v.isOnline = avail['is_online'] == true;
      final hours =
          ((avail['hours'] as List?) ?? []).cast<Map<String, dynamic>>();
      final blackoutRows =
          ((avail['blackouts'] as List?) ?? []).cast<Map<String, dynamic>>();
      final blackoutItems = blackoutRows
          .map((b) => VendorBlackout(
                startAt: _parseUtcDateTime(b['start_at']),
                endAt: _parseUtcDateTime(b['end_at']),
                reason: (b['reason'] ?? '').toString(),
                resourceId: (b['resource_id'] as num?)?.toInt(),
              ))
          .toList();
      final blackouts = blackoutRows
          .map((b) => (b['start_at'] ?? '').toString().split('T').first)
          .where((d) => d.isNotEmpty)
          .toList();
      if (hours.isNotEmpty) {
        final first = hours.first;
        v.schedule = VendorSchedule(
          startLocal:
              (first['start_local'] ?? '08:00').toString().substring(0, 5),
          endLocal: (first['end_local'] ?? '20:00').toString().substring(0, 5),
          isoWeekdays:
              hours.map((h) => (h['iso_weekday'] as num).toInt()).toList()
                ..sort(),
          allowImmediate: first['allow_immediate'] == null
              ? true
              : first['allow_immediate'] == true ||
                  first['allow_immediate'] == 1,
          blackouts: blackouts,
          blackoutItems: blackoutItems,
        );
      } else {
        v.schedule = v.schedule.copyWith(
          blackouts: blackouts,
          blackoutItems: blackoutItems,
        );
      }
    } catch (_) {}
    try {
      final docs = await api.fetchVendorDocuments(v.id);
      final map = <String, VendorDocumentItem>{};
      for (final d in docs) {
        final kind = (d['kind'] ?? '').toString();
        map[kind] = VendorDocumentItem(
          id: (d['id'] as num?)?.toInt(),
          kind: kind,
          fileName: (d['original_name'] ?? '$kind.pdf').toString(),
          scanStatus: (d['scan_status'] ?? 'PENDING').toString(),
        );
      }
      v.documents = map;
    } catch (_) {}
    try {
      final earnRows = await api.fetchVendorEarnings(v.id);
      vendorEarnings = earnRows.map(VendorEarningRow.fromJson).toList();
    } catch (_) {}
    try {
      final rateRows = await api.fetchVendorRateRequests(v.id);
      rateRequests = rateRows
          .map((r) => VendorRateRequest(
                id: r['id'].toString(),
                vendorId: v.id,
                serviceId: (r['service_id'] as num).toInt(),
                regularInr: (((r['regular_minor'] as num?) ?? 0) / 100).round(),
                premiumInr: (((r['premium_minor'] as num?) ?? 0) / 100).round(),
                status: (r['status'] ?? 'PENDING').toString(),
                reason: (r['reason'] ?? '').toString(),
              ))
          .toList();
    } catch (_) {}
    _emit();
  }

  Future<List<int>?> previewVendorDocument(VendorDocumentItem doc) async {
    final v = activeVendor;
    if (v == null || doc.id == null) {
      showNotice('Document not uploaded yet.');
      return doc.bytes;
    }
    try {
      final bytes = await api.downloadVendorDocument(
        vendorId: v.id,
        documentId: doc.id!,
      );
      return bytes;
    } on GumboxApiException catch (e) {
      showNotice(e.message);
      return null;
    }
  }

  DateTime _parseUtcDateTime(dynamic raw) {
    final s = (raw ?? '').toString().trim();
    if (s.isEmpty) return DateTime.now().toUtc();
    final hasZone = s.endsWith('Z') ||
        s.endsWith('z') ||
        RegExp(r'[+-]\d{2}:\d{2}$').hasMatch(s);
    final normalized = s.replaceFirst(' ', 'T');
    return DateTime.tryParse(hasZone ? normalized : '${normalized}Z') ??
        DateTime.now().toUtc();
  }

  BookingExtra? _parseBookingExtra(dynamic raw) {
    if (raw is! Map) return null;
    final m = raw.cast<String, dynamic>();
    final payStatus = (m['payment_status'] ?? '').toString().toUpperCase();
    final rawStatus = (m['status'] ?? 'PENDING').toString().toUpperCase();
    return BookingExtra(
      id: (m['id'] ?? '').toString(),
      amountInr: (((m['amount_minor'] as num?) ?? 0) / 100).round(),
      reasonCode: (m['reason_code'] ?? 'PART').toString(),
      status: payStatus == 'CAPTURED' ? 'PAID' : rawStatus,
      notes: (m['notes'] ?? '').toString(),
    );
  }

  Future<void> refreshBookings() async {
    if (isVendor && activeVendor == null) {
      bookings = [];
      _emit();
      return;
    }
    final rows = isVendor
        ? await api.fetchVendorJobs(activeVendor!.id)
        : await api.fetchBookings();
    bookings = rows.map((row) {
      final slot = _parseUtcDateTime(
        row['slot_start'] ?? row['scheduled_start_at'],
      );
      final totalMinor = (row['total_minor'] ?? row['quote_minor'] ?? 0) as num;
      final areaId = (row['area_id'] as num?)?.toInt() ??
          (areas.isNotEmpty ? areas.first.id : 0);
      final areaObj = areas.where((a) => a.id == areaId).firstOrNull;
      final cityName = (row['city_name'] ?? '').toString().isNotEmpty
          ? row['city_name'].toString()
          : (areaObj != null
              ? (cities.where((c) => c.id == areaObj.cityId).firstOrNull?.name ??
                  selectedCityName)
              : selectedCityName);
      final areaLabel = (row['area_label'] ?? '').toString().isNotEmpty
          ? row['area_label'].toString()
          : (areaObj?.label ?? cityName);
      final pStatus = (row['payment_status'] ?? '').toString().toUpperCase();

      return BookingRecord(
        id: row['id'].toString(),
        bookingCode: (row['booking_code'] ?? row['id']).toString(),
        serviceId: (row['service_id'] as num?)?.toInt() ??
            (services.isNotEmpty ? services.first.id : 0),
        serviceCode: (row['service_code'] ?? 'grid').toString(),
        serviceName: (row['service_name'] ?? 'Home service').toString(),
        serviceDescription: '',
        cityName: cityName,
        areaId: areaId,
        areaLabel: areaLabel,
        customerId: currentCustomer?.id ?? '',
        customerName:
            (row['customer_name'] ?? currentCustomer?.name ?? 'Customer')
                .toString(),
        vendorId: isVendor
            ? activeVendor?.id
            : row['vendor_id']?.toString(),
        vendorName: row['vendor_name']?.toString(),
        vendorAvgRating: (row['vendor_avg_rating'] as num?)?.toDouble(),
        vendorReviewCount:
            (row['vendor_review_count'] as num?)?.toInt() ?? 0,
        status: (row['status'] ?? 'CONFIRMED').toString(),
        mode: (row['mode'] ?? 'LATER').toString(),
        tier: (row['tier'] ?? 'REGULAR').toString(),
        slotStart: slot,
        durationMinutes: (row['duration_minutes'] as num?)?.toInt() ?? 60,
        amountInr: (totalMinor / 100).round(),
        payeeMode: (row['payee_mode'] ?? 'PLATFORM').toString(),
        paid: pStatus == 'CAPTURED',
        addressLine: (row['address_line'] ?? '').toString(),
        landmark: (row['landmark'] ?? '').toString(),
        accessNotes: (row['access_notes'] ?? '').toString(),
        contactMobile: (row['contact_mobile'] ?? '').toString(),
        instructions: (row['service_instructions'] ?? '').toString(),
        extra: _parseBookingExtra(row['extra']),
        rating: (row['rating'] as num?)?.toInt(),
        version: (row['version'] as num?)?.toInt() ?? 1,
      );
    }).toList();
    _emit();
  }

  Future<void> refreshNotifications() async {
    final rows = await api.fetchNotifications();
    notifications = rows.map(NotificationItem.fromJson).toList();
    _emit();
  }

  Future<void> refreshSubscriptions() async {
    final rows = await api.fetchMySubscriptions();
    subscriptions = rows.map((r) {
      final term = r['term'] as Map<String, dynamic>?;
      final endAt = DateTime.tryParse((term?['end_at'] ?? '').toString()) ??
          DateTime.now();
      final startAt = DateTime.tryParse((term?['start_at'] ?? '').toString()) ??
          DateTime.now();
      final planCode = (r['plan_code'] ?? '').toString();
      return SubscriptionRecord(
        id: (r['order_id'] ?? '').toString(),
        customerId: isVendor ? null : currentCustomer?.id,
        vendorId: isVendor ? activeVendor?.id : null,
        planLabel: planCode,
        tier: planCode.contains('PREMIUM')
            ? 'Premium'
            : planCode.contains('PLUS')
                ? 'Plus'
                : 'Regular',
        termMonths: (r['term_months'] as num?)?.toInt() ?? 1,
        amountInr: (((r['amount_minor'] as num?) ?? 0) / 100).round(),
        gateway: 'Gumbox',
        status: (r['status'] ?? 'OPEN').toString(),
        startAt: startAt,
        endAt: endAt,
        createdAt: DateTime.tryParse((r['created_at'] ?? '').toString()) ??
            DateTime.now(),
      );
    }).toList();

    // Update active customer Plus end date or vendor subscription end date
    if (!isVendor && currentCustomer != null) {
      final activePlus = subscriptions
          .where((s) =>
              s.planLabel == 'CUSTOMER_PLUS' &&
              s.status == 'PAID' &&
              s.endAt.isAfter(DateTime.now()))
          .toList()
        ..sort((a, b) => b.endAt.compareTo(a.endAt));
      final c = currentCustomer!;
      currentCustomer = CustomerProfile(
        id: c.id,
        name: c.name,
        email: c.email,
        mobile: c.mobile,
        cityName: c.cityName,
        cityId: c.cityId,
        active: c.active,
        membershipEnd: activePlus.firstOrNull?.endAt,
        notificationOptIn: c.notificationOptIn,
      );
    } else if (isVendor && activeVendor != null) {
      final activeSub = subscriptions
          .where((s) => s.status == 'PAID' && s.endAt.isAfter(DateTime.now()))
          .toList()
        ..sort((a, b) => b.endAt.compareTo(a.endAt));
      if (activeSub.isNotEmpty) {
        activeVendor!.subscriptionEnd = activeSub.first.endAt;
        if (activeSub.first.planLabel.contains('PREMIUM')) {
          activeVendor!.tier = 'PREMIUM';
        }
      }
    }
    _emit();
  }

  Future<void> signOut() async {
    try {
      await api.logout();
    } catch (_) {}
    await _tokenStorage.clear();
    isAuthenticated = false;
    showCustomerRegister = false;
    showVendorRegister = false;
    tabIndex = 0;
    vendorSubPage = null;
    currentCustomer = null;
    addresses = [];
    vendors = [];
    currentVendorId = '';
    bookings = [];
    rateRequests = [];
    vendorEarnings = [];
    subscriptions = [];
    notifications = [];
    apiPlans = [];
    _emit();
    showNotice('Signed out.');
  }
}
