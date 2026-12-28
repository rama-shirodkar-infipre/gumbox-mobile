part of 'store.dart';

extension GumboxStoreAuth on GumboxStore {
  // ---- Authentication ----
  Future<void> signInDemo({required String email, required String passcode}) async {
    final normalized = email.trim().toLowerCase();
    final roleDemo =
        isVendor ? 'vedvendor@gmail.com' : 'vedcustomer@gmail.com';
    if (passcode != 'Admin@123') {
      showNotice('Use the demo username and passcode shown here (Admin@123).');
      return;
    }
    if (!isVendor) {
      final matched = customers.where((c) =>
          c.email.toLowerCase() == normalized ||
          (normalized == roleDemo && c.id == 'demo')).firstOrNull;
      if (matched == null) {
        showNotice('Use a registered sample email or $roleDemo.');
        return;
      }
      currentCustomer = matched;
      selectedCityName = matched.cityName;
    } else {
      if (normalized != roleDemo) {
        final matched =
            vendors.where((v) => v.email.toLowerCase() == normalized).firstOrNull;
        if (matched == null) {
          showNotice('Use a registered business email or $roleDemo.');
          return;
        }
        currentVendorId = matched.id;
      }
    }
    isLiveApi = false;
    isAuthenticated = true;
    showCustomerRegister = false;
    showVendorRegister = false;
    tabIndex = 0;
    vendorSubPage = null;
    _emit();
    showNotice('Signed in to the demo.');
  }

  Future<bool> signInLiveApi({required String email, required String password}) async {
    isLoading = true;
    _emit();
    try {
      await api.login(
        email: email.trim(),
        password: password,
        deviceName: isVendor ? 'gumbox-vendor-mobile' : 'gumbox-customer-mobile',
      );
      isLiveApi = true;
      await _hydrateFromApi();
      isAuthenticated = true;
      showCustomerRegister = false;
      showVendorRegister = false;
      tabIndex = 0;
      vendorSubPage = null;
      showNotice('Signed in via live Gumbox API.');
      return true;
    } on GumboxApiException catch (e) {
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
    if (isLiveApi) {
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
        } else if (isVendor && displayName != null) {
          activeVendor.ownerName = displayName.trim();
        }
        _emit();
        showNotice('Profile updated.');
        return true;
      } on GumboxApiException catch (e) {
        showNotice(e.message);
        return false;
      }
    }
    if (!isVendor && currentCustomer != null) {
      final c = currentCustomer!;
      currentCustomer = CustomerProfile(
        id: c.id,
        name: displayName?.trim() ?? c.name,
        email: c.email,
        mobile: c.mobile,
        cityName: c.cityName,
        cityId: c.cityId,
        active: c.active,
        membershipEnd: c.membershipEnd,
        notificationOptIn: notificationOptIn ?? c.notificationOptIn,
      );
    } else if (isVendor && displayName != null) {
      activeVendor.ownerName = displayName.trim();
    }
    _emit();
    showNotice('Profile updated.');
    return true;
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (!isLiveApi) {
      showNotice('Password updated (demo mode).');
      return true;
    }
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
      return await signInLiveApi(email: email.trim(), password: password);
    } on GumboxApiException catch (e) {
      showNotice(e.message);
      return false;
    } finally {
      isLoading = false;
      _emit();
    }
  }

  Future<void> _hydrateFromApi() async {
    final me = await api.fetchMe();
    final apiCities = await api.fetchCities();
    if (apiCities.isNotEmpty) {
      cities = apiCities.map(PilotCity.fromJson).toList();
      final fetchedAreas = <ServiceArea>[];
      for (final city in cities) {
        final cityAreas = await api.fetchServiceAreas(city.id);
        fetchedAreas.addAll(cityAreas.map(ServiceArea.fromJson));
      }
      if (fetchedAreas.isNotEmpty) areas = fetchedAreas;
    }

    final cats = await api.fetchCategories();
    final catMap = {
      for (final c in cats) (c['id'] as num).toInt(): (c['name'] ?? '').toString()
    };
    final svcs = await api.fetchServices();
    if (svcs.isNotEmpty) {
      final prevRatesByCode = {
        for (final s in services) s.code: s.ratesByCity,
      };
      services = svcs
          .map((raw) => ServiceItem.fromJson(
                raw,
                categoryName: catMap[(raw['category_id'] as num?)?.toInt() ?? 0],
                fallbackRates:
                    prevRatesByCode[(raw['code'] ?? '').toString().toLowerCase()],
              ))
          .toList();
    }

    if (!isVendor) {
      currentCustomer = CustomerProfile(
        id: me['id'].toString(),
        name: (me['display_name'] ?? 'Customer').toString(),
        email: (me['email'] ?? '').toString(),
        mobile: (me['mobile'] ?? '').toString(),
        cityName: cities.first.name,
        cityId: cities.first.id,
      );
      selectedCityName = cities.first.name;
      final addrRows = await api.fetchAddresses();
      addresses = addrRows.map(CustomerAddress.fromJson).toList();
      final planRows = await api.fetchPlans();
      apiPlans = planRows.map(PlanPriceOption.fromJson).toList();
      for (final p in apiPlans) {
        if (p.planCode == 'CUSTOMER_PLUS') {
          customerPlusPrices[p.termMonths] = p.netInr;
        }
      }
    } else {
      final vRows = await api.fetchVendors();
      if (vRows.isNotEmpty) {
        final mapped = <VendorProfile>[];
        for (final row in vRows) {
          final id = row['id'].toString();
          final detail = await api.fetchVendorDetail(id);
          final primaryAreaId = (detail['primary_area_id'] as num?)?.toInt() ??
              (areas.isNotEmpty ? areas.first.id : 1);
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
        currentVendorId = mapped.first.id;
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
    if (!isLiveApi || !isVendor || vendors.isEmpty) return;
    final v = activeVendor;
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
      final hours = ((avail['hours'] as List?) ?? []).cast<Map<String, dynamic>>();
      if (hours.isNotEmpty) {
        final first = hours.first;
        final blackouts = ((avail['blackouts'] as List?) ?? [])
            .map((b) => (b['start_at'] ?? '').toString().split('T').first)
            .where((d) => d.isNotEmpty)
            .toList();
        v.schedule = VendorSchedule(
          startLocal: (first['start_local'] ?? '08:00').toString().substring(0, 5),
          endLocal: (first['end_local'] ?? '20:00').toString().substring(0, 5),
          isoWeekdays: hours.map((h) => (h['iso_weekday'] as num).toInt()).toList()
            ..sort(),
          allowImmediate: first['allow_immediate'] == null
              ? true
              : first['allow_immediate'] == true || first['allow_immediate'] == 1,
          blackouts: blackouts,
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

  Future<bool> previewVendorDocument(VendorDocumentItem doc) async {
    if (!isLiveApi || doc.id == null) {
      showNotice('Sample document: ${doc.fileName}');
      return true;
    }
    try {
      final bytes = await api.downloadVendorDocument(
        vendorId: activeVendor.id,
        documentId: doc.id!,
      );
      showNotice('Downloaded ${doc.fileName} (${bytes.length} bytes).');
      return true;
    } on GumboxApiException catch (e) {
      showNotice(e.message);
      return false;
    }
  }

  Future<void> refreshBookings() async {
    if (!isLiveApi) return;
    final rows = isVendor
        ? await api.fetchVendorJobs(currentVendorId)
        : await api.fetchBookings();
    bookings = rows.map((row) {
      final slot = DateTime.tryParse(
            (row['slot_start'] ?? row['scheduled_start_at'] ?? '').toString(),
          ) ??
          DateTime.now();
      final totalMinor =
          (row['total_minor'] ?? row['quote_minor'] ?? 0) as num;
      return BookingRecord(
        id: row['id'].toString(),
        bookingCode: (row['booking_code'] ?? row['id']).toString(),
        serviceId: services.isNotEmpty ? services.first.id : 1,
        serviceCode: 'grid',
        serviceName: (row['service_name'] ?? 'Home service').toString(),
        serviceDescription: '',
        cityName: selectedCityName,
        areaId: areas.isNotEmpty ? areas.first.id : 1,
        areaLabel: areas.isNotEmpty ? areas.first.label : selectedCityName,
        customerId: currentCustomer?.id ?? 'api-customer',
        customerName: currentCustomer?.name ?? 'Customer',
        vendorId: isVendor ? currentVendorId : null,
        status: (row['status'] ?? 'CONFIRMED').toString(),
        mode: (row['mode'] ?? 'LATER').toString(),
        tier: (row['tier'] ?? 'REGULAR').toString(),
        slotStart: slot,
        durationMinutes: 60,
        amountInr: (totalMinor / 100).round(),
        version: (row['version'] as num?)?.toInt() ?? 1,
      );
    }).toList();
    _emit();
  }

  Future<void> refreshNotifications() async {
    if (!isLiveApi) return;
    final rows = await api.fetchNotifications();
    notifications = rows.map(NotificationItem.fromJson).toList();
    _emit();
  }

  Future<void> refreshSubscriptions() async {
    if (!isLiveApi) return;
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
        vendorId: isVendor ? currentVendorId : null,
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
    _emit();
  }

  Future<void> signOut() async {
    if (isLiveApi) {
      try {
        await api.logout();
      } catch (_) {}
    }
    isAuthenticated = false;
    isLiveApi = false;
    showCustomerRegister = false;
    showVendorRegister = false;
    tabIndex = 0;
    vendorSubPage = null;
    _emit();
    showNotice('Signed out.');
  }

  void resetDemo() {
    isLiveApi = false;
    isAuthenticated = false;
    showCustomerRegister = false;
    showVendorRegister = false;
    tabIndex = 0;
    vendorSubPage = null;
    selectedCityName = 'Goa';
    selectedCategory = 'all';
    searchQuery = '';
    bookingStatusFilter = 'active';
    serviceLimit = 3;
    bookingLimit = 3;
    _seedDemoData();
    _emit();
    showNotice('Sample data restored.');
  }

  // ---- Customer Registration ----
  Future<bool> registerCustomerAccount({
    required String name,
    required String mobile,
    required String email,
    required String cityName,
    String? password,
    required bool liveApi,
  }) async {
    if (liveApi) {
      isLoading = true;
      _emit();
      try {
        final city = cities.firstWhere((c) => c.name == cityName);
        final mobileE164 =
            mobile.startsWith('+91') ? mobile : '+91${mobile.trim()}';
        await api.registerCustomer(
          displayName: name.trim(),
          email: email.trim(),
          mobileE164: mobileE164,
          password: password ?? '',
          cityId: city.id,
        );
        return await signInLiveApi(email: email.trim(), password: password ?? '');
      } on GumboxApiException catch (e) {
        showNotice(e.message);
        return false;
      } finally {
        isLoading = false;
        _emit();
      }
    }

    final lower = email.trim().toLowerCase();
    if (lower == 'vedcustomer@gmail.com' ||
        customers.any((c) => c.email.toLowerCase() == lower)) {
      showNotice('Enter a name and a unique sample email address.');
      return false;
    }
    final account = CustomerProfile(
      id: _txId('CUST'),
      name: name.trim(),
      email: lower,
      mobile: mobile.trim(),
      cityName: cityName,
    );
    customers.add(account);
    currentCustomer = account;
    selectedCityName = cityName;
    isAuthenticated = true;
    showCustomerRegister = false;
    tabIndex = 0;
    _emit();
    showNotice(
      'Free demo account created. Use your sample email and passcode Admin@123 to sign in again.',
    );
    return true;
  }

}
