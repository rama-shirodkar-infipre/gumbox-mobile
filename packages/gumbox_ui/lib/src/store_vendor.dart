part of 'store.dart';

extension GumboxStoreVendor on GumboxStore {
  // ---- Customer Membership ----
  Future<void> buyCustomerPlus({
    required int termMonths,
    required String gateway,
    required String method,
    required String simulatedResult,
  }) async {
    final customer = currentCustomer;
    if (customer == null) return;

    if (isLiveApi) {
      final plan = apiPlans
          .where((p) =>
              p.planCode == 'CUSTOMER_PLUS' && p.termMonths == termMonths)
          .firstOrNull;
      if (plan == null) {
        showNotice('No active Gumbox Plus plan found for this duration.');
        return;
      }
      try {
        final order = await api.createSubscriptionOrder(planPriceId: plan.id);
        final checkout = await api.createPaymentCheckout(
          purpose: 'SUBSCRIPTION',
          targetId: order['order_id'].toString(),
          gateway: gateway.toUpperCase(),
          method: method.toUpperCase().replaceAll(' ', '_'),
        );
        await api.mockCapturePayment(checkout['attempt_id'].toString());
        await refreshSubscriptions();
        showNotice('Gumbox Plus payment captured via live API.');
      } on GumboxApiException catch (e) {
        showNotice(e.message);
      }
      return;
    }

    final start = customer.hasPlus ? customer.membershipEnd! : DateTime.now();
    final end = _addMonths(start, termMonths);
    final amount = customerPlusPrices[termMonths] ?? 149;
    final status = simulatedResult == 'Success' ? 'Paid' : simulatedResult;

    final record = SubscriptionRecord(
      id: _txId('SUB'),
      customerId: customer.id,
      planLabel: 'Plus Â· $termMonths mo',
      tier: 'Plus',
      termMonths: termMonths,
      amountInr: amount,
      gateway: gateway,
      method: method,
      status: status,
      startAt: start,
      endAt: end,
      createdAt: DateTime.now(),
    );
    subscriptions.insert(0, record);
    if (status == 'Paid') {
      currentCustomer = CustomerProfile(
        id: customer.id,
        name: customer.name,
        email: customer.email,
        mobile: customer.mobile,
        cityName: customer.cityName,
        cityId: customer.cityId,
        active: customer.active,
        membershipEnd: end,
        notificationOptIn: customer.notificationOptIn,
      );
      showNotice('Gumbox Plus is active through ${GumboxCopy.formatDate(end)}.');
    } else {
      showNotice(
        'Payment ${status.toLowerCase()}. Your current plan is unchanged.',
      );
    }
    _emit();
  }

  // ---- Vendor Operations ----
  Future<void> toggleVendorOnline() async {
    final v = activeVendor;
    if (!v.isOnline && (!v.isApproved || !v.hasActiveSubscription)) {
      showNotice(
        'An approved application and an active subscription are required.',
      );
      return;
    }
    if (isLiveApi) {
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
      return;
    }

    v.isOnline = !v.isOnline;
    _emit();
    showNotice(v.isOnline ? 'You are now online.' : 'You are now offline.');
  }

  Future<void> saveVendorSchedule(VendorSchedule schedule) async {
    final v = activeVendor;
    if (isLiveApi) {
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
      } on GumboxApiException catch (e) {
        showNotice(e.message);
        return;
      }
    }
    v.schedule = schedule;
    _emit();
    showNotice('Working hours saved.');
  }

  Future<void> saveVendorCoverage({
    required int primaryAreaId,
    required List<int> coverageAreaIds,
    required List<int> serviceIds,
  }) async {
    final v = activeVendor;
    if (!coverageAreaIds.contains(primaryAreaId) || serviceIds.isEmpty) {
      showNotice('Include the primary service area and at least one service.');
      return;
    }
    if (isLiveApi) {
      try {
        await api.updateVendorCoverage(
          vendorId: v.id,
          expectedVersion: v.applicationVersion,
          areaIds: coverageAreaIds,
          serviceIds: serviceIds,
        );
      } on GumboxApiException catch (e) {
        showNotice(e.message);
        return;
      }
    }
    v.primaryAreaId = primaryAreaId;
    v.coverageAreaIds = coverageAreaIds;
    v.serviceIds = serviceIds;
    _emit();
    showNotice('Coverage saved.');
  }

  void saveVendorBlockedSlots(List<String> blocked) {
    activeVendor.blockedSlots = blocked;
    _emit();
    showNotice('Availability saved.');
  }

  Future<void> proposeRate({
    required int serviceId,
    required int regularInr,
    required int premiumInr,
  }) async {
    final v = activeVendor;
    if (rateRequests.any((r) =>
        r.vendorId == v.id &&
        r.serviceId == serviceId &&
        r.status == 'PENDING')) {
      showNotice('A proposal for this service is already pending.');
      return;
    }
    if (isLiveApi) {
      try {
        await api.createVendorRateRequest(
          vendorId: v.id,
          serviceId: serviceId,
          regularMinor: regularInr * 100,
          premiumMinor: premiumInr * 100,
        );
      } on GumboxApiException catch (e) {
        showNotice(e.message);
        return;
      }
    }
    rateRequests.insert(
      0,
      VendorRateRequest(
        id: 'rate-${DateTime.now().millisecondsSinceEpoch}',
        vendorId: v.id,
        serviceId: serviceId,
        regularInr: regularInr,
        premiumInr: premiumInr,
        status: 'PENDING',
      ),
    );
    _emit();
    showNotice('Submitted for admin approval.');
  }

  Future<void> buyVendorSubscription({
    required String tier, // REGULAR | PREMIUM
    required int termMonths,
    required String gateway,
    required String method,
    required String simulatedResult,
  }) async {
    final v = activeVendor;
    if (isLiveApi) {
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
        );
        final checkout = await api.createPaymentCheckout(
          purpose: 'SUBSCRIPTION',
          targetId: order['order_id'].toString(),
          gateway: gateway.toUpperCase(),
          method: method.toUpperCase().replaceAll(' ', '_'),
        );
        await api.mockCapturePayment(checkout['attempt_id'].toString());
        await refreshSubscriptions();
        showNotice('Subscription payment captured via live API.');
      } on GumboxApiException catch (e) {
        showNotice(e.message);
      }
      return;
    }
    final prices = vendorPlanPrices[v.displayType]?[tier == 'PREMIUM' ? 'Premium' : 'Regular'] ??
        [199, 549, 1899];
    final idx = switch (termMonths) { 1 => 0, 3 => 1, _ => 2 };
    final amount = prices[idx];
    final now = DateTime.now();
    final sameTierActive = v.hasActiveSubscription && v.tier == tier;
    final start = sameTierActive ? v.subscriptionEnd! : now;
    final end = _addMonths(start, termMonths);
    final status = simulatedResult == 'Success' ? 'Paid' : simulatedResult;

    subscriptions.insert(
      0,
      SubscriptionRecord(
        id: _txId('SUB'),
        vendorId: v.id,
        planLabel: '${tier == 'PREMIUM' ? 'Premium' : 'Regular'} Â· $termMonths mo',
        tier: tier == 'PREMIUM' ? 'Premium' : 'Regular',
        termMonths: termMonths,
        amountInr: amount,
        gateway: gateway,
        method: method,
        status: status,
        startAt: start,
        endAt: end,
        createdAt: now,
      ),
    );
    if (status == 'Paid') {
      v.subscriptionEnd = end;
      v.tier = tier;
      showNotice('Subscription payment received by Gumbox.');
    } else {
      showNotice(
        'Payment ${status.toLowerCase()}. Your current plan is unchanged.',
      );
    }
    _emit();
  }

  Future<void> submitVendorRegistration({
    required VendorProfile profile,
    required bool isEditing,
  }) async {
    if (isLiveApi) {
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
          if (entry.value.id != null) continue;
          final bytes = entry.value.bytes ??
              utf8.encode('%PDF-1.4\n% Gumbox sample ${entry.key}\n%%EOF\n');
          await api.uploadVendorDocument(
            vendorId: vendorId,
            kind: entry.key,
            fileName: entry.value.fileName,
            bytes: bytes,
          );
        }

        if (!isEditing) {
          await api.submitVendorApplication(
            vendorId: vendorId,
            expectedVersion: version,
          );
        }
        await _hydrateFromApi();
        currentVendorId = vendorId;
        showVendorRegister = false;
        vendorResubmitting = false;
        tabIndex = 3;
        vendorSubPage = isEditing ? null : 'application';
        showNotice(
          isEditing
              ? 'Vendor details saved.'
              : 'Application submitted via live API.',
        );
      } on GumboxApiException catch (e) {
        showNotice(e.message);
      } finally {
        isLoading = false;
        _emit();
      }
      return;
    }

    final existingIdx = vendors.indexWhere((v) => v.id == profile.id);
    if (existingIdx >= 0) {
      profile.history.add(
        isEditing
            ? 'Business profile updated'
            : 'Application resubmitted for review',
      );
      if (!isEditing) {
        profile.reviewStatus = 'PENDING';
        profile.reviewReason = '';
      }
      vendors[existingIdx] = profile;
    } else {
      profile.reviewStatus = 'PENDING';
      profile.history = ['Application submitted for review'];
      vendors.add(profile);
    }
    currentVendorId = profile.id;
    isAuthenticated = true;
    showVendorRegister = false;
    vendorResubmitting = false;
    tabIndex = 3;
    vendorSubPage = isEditing ? null : 'application';
    _emit();
    showNotice(
      isEditing
          ? 'Vendor details saved.'
          : 'Application submitted to Web admin.',
    );
  }

  Future<void> addCustomerAddress(CustomerAddress address) async {
    if (isLiveApi) {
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
      return;
    }
    addresses.add(CustomerAddress(
      id: _nextAddressId++,
      label: address.label,
      areaId: address.areaId,
      addressLine: address.addressLine,
      propertyType: address.propertyType,
      landmark: address.landmark,
      contactName: address.contactName,
      contactMobile: address.contactMobile,
      accessNotes: address.accessNotes,
    ));
    _emit();
    showNotice('Address saved.');
  }

  Future<void> updateCustomerAddress(CustomerAddress address) async {
    if (isLiveApi) {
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
      return;
    }
    final idx = addresses.indexWhere((a) => a.id == address.id);
    if (!address.active) {
      addresses.removeWhere((a) => a.id == address.id);
      showNotice('Address removed.');
    } else if (idx >= 0) {
      addresses[idx] = address;
      showNotice('Address updated.');
    }
    _emit();
  }

  void markNotificationRead(NotificationItem item) {
    item.readAt = DateTime.now();
    if (isLiveApi) {
      api.markNotificationRead(item.id).catchError((_) {});
    }
    _emit();
  }

}
