part of 'store.dart';

extension GumboxStoreVendor on GumboxStore {
  Future<void> buyCustomerPlus({
    required int termMonths,
    required String gateway,
    required String method,
    String mockOutcome = 'CAPTURE',
  }) async {
    final plan = apiPlans
        .where((p) =>
            p.planCode == 'CUSTOMER_PLUS' && p.termMonths == termMonths)
        .firstOrNull;
    if (plan == null) {
      showNotice('No active Gumbox Plus plan found for this duration.');
      return;
    }
    try {
      final order = await api.createSubscriptionOrder(
        planPriceId: plan.id,
        idempotencyKey: _uuidV4(),
      );
      final checkout = await api.createPaymentCheckout(
        purpose: 'SUBSCRIPTION',
        targetId: order['order_id'].toString(),
        gateway: gateway.toUpperCase(),
        method: method.toUpperCase().replaceAll(' ', '_'),
        idempotencyKey: _uuidV4(),
      );
      await _completeMockPayment(checkout['attempt_id'].toString(), mockOutcome);
      await refreshSubscriptions();
      showNotice(_mockOutcomeNotice(mockOutcome, 'Gumbox Plus activated.'));
    } on GumboxApiException catch (e) {
      showNotice(e.message);
    }
  }

  Future<void> toggleVendorOnline() async {
    final v = activeVendor;
    if (v == null) return;
    try {
      await api.updateVendorAvailability(
        vendorId: v.id,
        isOnline: !v.isOnline,
      );
      v.isOnline = !v.isOnline;
      _emit();
      showNotice(v.isOnline ? 'You are now online.' : 'You are now offline.');
    } on GumboxApiException catch (e) {
      showNotice(e.message);
    }
  }

  Future<void> saveVendorSchedule(VendorSchedule schedule) async {
    final v = activeVendor;
    if (v == null) return;
    try {
      await api.updateVendorAvailability(
        vendorId: v.id,
        hours: schedule.isoWeekdays
            .map((d) => {
                  'iso_weekday': d,
                  'start_local': schedule.startLocal,
                  'end_local': schedule.endLocal,
                  'allow_immediate': schedule.allowImmediate,
                })
            .toList(),
      );
      v.schedule = schedule;
      _emit();
      showNotice('Working hours saved.');
    } on GumboxApiException catch (e) {
      showNotice(e.message);
    }
  }

  Future<bool> saveVendorBlackouts(List<VendorBlackout> items) async {
    final v = activeVendor;
    if (v == null) return false;
    try {
      final nowUtc = DateTime.now().toUtc();
      final futureItems =
          items.where((b) => b.startAt.toUtc().isAfter(nowUtc)).toList();
      await api.updateVendorAvailability(
        vendorId: v.id,
        blackouts: futureItems.map((b) => b.toApiJson()).toList(),
      );
      v.schedule = v.schedule.copyWith(
        blackoutItems: futureItems,
        blackouts: futureItems
            .map((b) => GumboxCopy.formatDateKey(b.startAt))
            .toList(),
      );
      _emit();
      showNotice(futureItems.isEmpty
          ? 'All blocked slots removed.'
          : 'Blocked slots updated.');
      return true;
    } on GumboxApiException catch (e) {
      showNotice(e.message);
      return false;
    }
  }

  Future<void> saveVendorCoverage({
    required int primaryAreaId,
    required List<int> coverageAreaIds,
    required List<int> serviceIds,
  }) async {
    final v = activeVendor;
    if (v == null) return;
    if (!coverageAreaIds.contains(primaryAreaId) || serviceIds.isEmpty) {
      showNotice('Include the primary service area and at least one service.');
      return;
    }
    try {
      await api.updateVendorCoverage(
        vendorId: v.id,
        expectedVersion: v.applicationVersion,
        areaIds: coverageAreaIds,
        serviceIds: serviceIds,
      );
      v.primaryAreaId = primaryAreaId;
      v.coverageAreaIds = coverageAreaIds;
      v.serviceIds = serviceIds;
      _emit();
      showNotice('Coverage saved.');
    } on GumboxApiException catch (e) {
      showNotice(e.message);
    }
  }

  Future<void> proposeRate({
    required int serviceId,
    required int regularInr,
    required int premiumInr,
  }) async {
    final v = activeVendor;
    if (v == null) return;
    try {
      await api.createVendorRateRequest(
        vendorId: v.id,
        serviceId: serviceId,
        regularMinor: regularInr * 100,
        premiumMinor: premiumInr * 100,
      );
      await refreshVendorWorkspace();
      showNotice('Rate proposal submitted for approval.');
    } on GumboxApiException catch (e) {
      showNotice(e.message);
    }
  }

  Future<void> buyVendorSubscription({
    required String tier,
    required int termMonths,
    required String gateway,
    required String method,
    bool acknowledgeImmediateTierChange = false,
    String mockOutcome = 'CAPTURE',
  }) async {
    final v = activeVendor;
    if (v == null) return;
    final prefix = v.vendorType == 'AGENCY' ? 'AGENCY_' : 'PRO_';
    final planCode = '$prefix${tier == 'PREMIUM' ? 'PREMIUM' : 'REGULAR'}';
    final plan = apiPlans
        .where((p) => p.planCode == planCode && p.termMonths == termMonths)
        .firstOrNull;
    if (plan == null) {
      showNotice('No active $planCode plan found for $termMonths month(s).');
      return;
    }
    try {
      final order = await api.createSubscriptionOrder(
        planPriceId: plan.id,
        vendorId: v.id,
        acknowledgeImmediateTierChange: acknowledgeImmediateTierChange,
        idempotencyKey: _uuidV4(),
      );
      final checkout = await api.createPaymentCheckout(
        purpose: 'SUBSCRIPTION',
        targetId: order['order_id'].toString(),
        gateway: gateway.toUpperCase(),
        method: method.toUpperCase().replaceAll(' ', '_'),
        idempotencyKey: _uuidV4(),
      );
      await _completeMockPayment(checkout['attempt_id'].toString(), mockOutcome);
      await refreshSubscriptions();
      showNotice(_mockOutcomeNotice(mockOutcome, 'Subscription activated.'));
    } on GumboxApiException catch (e) {
      showNotice(e.message);
    }
  }

  Future<bool> saveVendorDraft({required VendorProfile profile}) async {
    return submitVendorRegistration(profile: profile, isEditing: true);
  }

  Future<bool> submitVendorRegistration({
    required VendorProfile profile,
    required bool isEditing,
  }) async {
    isLoading = true;
    _emit();
    try {
      String vendorId = profile.id;
      int version = profile.applicationVersion;
      if (!vendors.any((v) => v.id == profile.id)) {
        final created = await api.createVendor({
          'business_name': profile.name,
          'owner_name': profile.ownerName,
          'business_email': profile.email,
          'mobile': profile.mobile.startsWith('+91')
              ? profile.mobile
              : '+91${profile.mobile}',
          'vendor_type': profile.vendorType,
          'legal_entity': profile.legalEntity,
          'primary_area_id': profile.primaryAreaId,
          'operating_address': profile.operatingAddress,
          'operating_pin': profile.operatingPin,
          'experience_years': profile.experienceYears,
          'team_size': profile.teamSize,
          'description': profile.description,
          'languages': profile.languages,
          'preferred_tier': profile.tier,
        });
        vendorId = created['id'].toString();
        version = (created['application_version'] as num?)?.toInt() ?? 1;
      } else {
        final updated = await api.updateVendorApplication(vendorId, {
          'expected_version': version,
          'business_name': profile.name,
          'owner_name': profile.ownerName,
          'operating_address': profile.operatingAddress,
          'experience_years': profile.experienceYears,
          'team_size': profile.teamSize,
          'description': profile.description,
          'languages': profile.languages,
          'preferred_tier': profile.tier,
        });
        version = (updated['application_version'] as num?)?.toInt() ?? version;
      }

      await api.updateVendorCoverage(
        vendorId: vendorId,
        expectedVersion: version,
        areaIds: profile.coverageAreaIds,
        serviceIds: profile.serviceIds,
      );

      for (final entry in profile.documents.entries) {
        if (entry.value.id != null || entry.value.bytes == null) continue;
        await api.uploadVendorDocument(
          vendorId: vendorId,
          kind: entry.key,
          fileName: entry.value.fileName,
          bytes: entry.value.bytes!,
        );
      }

      if (!isEditing) {
        await api.submitVendorApplication(
          vendorId: vendorId,
          expectedVersion: version,
        );
      }
      await hydrateFromApi();
      currentVendorId = vendorId;
      showVendorRegister = false;
      vendorResubmitting = false;
      tabIndex = 3;
      vendorSubPage = isEditing ? null : 'application';
      showNotice(
        isEditing ? 'Vendor details saved.' : 'Application submitted.',
      );
      return true;
    } on GumboxApiException catch (e) {
      showNotice(e.message);
      return false;
    } finally {
      isLoading = false;
      _emit();
    }
  }

  Future<void> addCustomerAddress(CustomerAddress address) async {
    try {
      final created = await api.createAddress({
        'label': address.label,
        'area_id': address.areaId,
        'address_line': address.addressLine,
        'property_type': address.propertyType,
        if (address.landmark.isNotEmpty) 'landmark': address.landmark,
        'contact_mobile': address.contactMobile.startsWith('+91')
            ? address.contactMobile
            : '+91${address.contactMobile}',
        if (address.accessNotes.isNotEmpty) 'access_notes': address.accessNotes,
      });
      addresses.add(CustomerAddress.fromJson(created));
      _emit();
      showNotice('Address saved.');
    } on GumboxApiException catch (e) {
      showNotice(e.message);
    }
  }

  Future<void> updateCustomerAddress(CustomerAddress address) async {
    try {
      final updated = await api.updateAddress(address.id, {
        'label': address.label,
        'area_id': address.areaId,
        'address_line': address.addressLine,
        'property_type': address.propertyType,
        if (address.landmark.isNotEmpty) 'landmark': address.landmark,
        'contact_mobile': address.contactMobile.startsWith('+91')
            ? address.contactMobile
            : '+91${address.contactMobile}',
        if (address.accessNotes.isNotEmpty) 'access_notes': address.accessNotes,
        'is_active': address.active,
      });
      final idx = addresses.indexWhere((a) => a.id == address.id);
      final parsed = CustomerAddress.fromJson(updated);
      if (!parsed.active) {
        addresses.removeWhere((a) => a.id == address.id);
      } else if (idx >= 0) {
        addresses[idx] = parsed;
      }
      _emit();
      showNotice(parsed.active ? 'Address updated.' : 'Address removed.');
    } on GumboxApiException catch (e) {
      showNotice(e.message);
    }
  }

  void markNotificationRead(NotificationItem item) {
    item.readAt = DateTime.now();
    api.markNotificationRead(item.id).catchError((_) {});
    _emit();
  }
}
