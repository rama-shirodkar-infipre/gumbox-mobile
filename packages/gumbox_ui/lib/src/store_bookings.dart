part of 'store.dart';

extension GumboxStoreBookings on GumboxStore {
  // ---- Availability & Booking ----
  List<AvailableSlotMatch> findAvailableVisits({
    required ServiceItem service,
    required String cityName,
    required int areaId,
    required DateTime day,
    required String mode, // NOW | LATER
    String? excludeBookingId,
  }) {
    final now = DateTime.now();
    final todayKey = GumboxCopy.formatDateKey(now);
    final dayKey = GumboxCopy.formatDateKey(day);
    final eligibleVendors = vendors.where((v) =>
        v.isSchedulable &&
        v.cityName == cityName &&
        v.serviceIds.contains(service.id) &&
        v.coverageAreaIds.contains(areaId));

    final matches = <int, List<VendorProfile>>{};
    final totalMinutes = service.durationMinutes + service.bufferMinutes;

    for (final v in eligibleVendors) {
      final sched = v.schedule;
      if (!sched.isoWeekdays.contains(day.weekday)) continue;
      if (sched.blackouts.contains(dayKey)) continue;
      if (mode == 'NOW' &&
          (!service.allowImmediate || !sched.allowImmediate || dayKey != todayKey)) {
        continue;
      }
      final startMin = _minutesFromHm(sched.startLocal);
      final endMin = _minutesFromHm(sched.endLocal);
      for (var m = startMin; m + totalMinutes <= endMin; m += 30) {
        final candidate = DateTime(day.year, day.month, day.day, m ~/ 60, m % 60);
        if (candidate.isBefore(now)) continue;
        if (mode == 'NOW' &&
            candidate.isAfter(now.add(const Duration(hours: 2)))) {
          continue;
        }
        final candEnd = candidate.add(Duration(minutes: totalMinutes));
        final busy = bookings.any((b) {
          if (b.id == excludeBookingId ||
              b.vendorId != v.id ||
              !const ['CONFIRMED', 'EN_ROUTE', 'IN_PROGRESS'].contains(b.status)) {
            return false;
          }
          final bEnd = b.slotStart
              .add(Duration(minutes: b.durationMinutes + b.bufferMinutes));
          return candidate.isBefore(bEnd) && candEnd.isAfter(b.slotStart);
        });
        if (busy) continue;
        matches.putIfAbsent(candidate.millisecondsSinceEpoch, () => []).add(v);
      }
    }

    final result = matches.entries.map((entry) {
      final sorted = entry.value
        ..sort((a, b) {
          final tierCmp =
              (b.tier == 'PREMIUM' ? 1 : 0) - (a.tier == 'PREMIUM' ? 1 : 0);
          if (tierCmp != 0) return tierCmp;
          final areaCmp =
              (b.primaryAreaId == areaId ? 1 : 0) - (a.primaryAreaId == areaId ? 1 : 0);
          if (areaCmp != 0) return areaCmp;
          return a.name.compareTo(b.name);
        });
      final top = sorted.first;
      return AvailableSlotMatch(
        slotStart: DateTime.fromMillisecondsSinceEpoch(entry.key),
        vendorId: top.id,
        vendorName: top.name,
        amountInr: quoteForService(service, cityName, 'REGULAR', top.id),
      );
    }).toList()
      ..sort((a, b) => a.slotStart.compareTo(b.slotStart));

    return result;
  }

  int quoteForService(
    ServiceItem service,
    String cityName,
    String tier,
    String? vendorId,
  ) {
    final approved = vendorId == null
        ? null
        : rateRequests
            .where((r) =>
                r.vendorId == vendorId &&
                r.serviceId == service.id &&
                r.status == 'APPROVED')
            .firstOrNull;
    final isPremium = tier.toUpperCase() == 'PREMIUM';
    final baseRates = service.ratesFor(cityName);
    final base = isPremium
        ? (approved?.premiumInr ?? baseRates.$2)
        : (approved?.regularInr ?? baseRates.$1);
    final plusOff = isPremium && (currentCustomer?.hasPlus ?? false) ? 50 : 0;
    return max(0, base - plusOff);
  }

  Future<BookingRecord?> confirmBooking({
    required ServiceItem service,
    required String cityName,
    required int areaId,
    required String mode,
    required String tier,
    required AvailableSlotMatch slot,
    required String addressLine,
    required String propertyType,
    required String contactMobile,
    String landmark = '',
    String accessNotes = '',
    String instructions = '',
  }) async {
    if (isLiveApi) {
      isLoading = true;
      _emit();
      try {
        final quote = await api.createBookingQuote(
          serviceId: service.id,
          areaId: areaId,
          mode: mode,
          tier: tier,
          slotStartIso:
              mode == 'LATER' ? slot.slotStart.toUtc().toIso8601String() : null,
        );
        int addressId;
        if (addresses.any((a) => a.areaId == areaId)) {
          addressId = addresses.firstWhere((a) => a.areaId == areaId).id;
        } else {
          final createdAddr = await api.createAddress({
            'label': GumboxCopy.formatPropertyType(propertyType),
            'area_id': areaId,
            'address_line': addressLine,
            'property_type': propertyType,
            if (landmark.isNotEmpty) 'landmark': landmark,
            'contact_mobile': contactMobile.startsWith('+91')
                ? contactMobile
                : '+91$contactMobile',
            if (accessNotes.isNotEmpty) 'access_notes': accessNotes,
          });
          final newAddr = CustomerAddress.fromJson(createdAddr);
          addresses.add(newAddr);
          addressId = newAddr.id;
        }
        await api.createBooking(
          quoteToken: quote['quote_token'].toString(),
          addressId: addressId,
          serviceInstructions: instructions,
          idempotencyKey: _uuidV4(),
        );
        await refreshBookings();
        tabIndex = 1;
        showNotice('Booking confirmed via live API.');
        return bookings.firstOrNull;
      } on GumboxApiException catch (e) {
        showNotice(e.message);
        return null;
      } finally {
        isLoading = false;
        _emit();
      }
    }

    final amount = quoteForService(service, cityName, tier, slot.vendorId);
    final code = 'GBX-${_nextBookingNum++}';
    final record = BookingRecord(
      id: code,
      bookingCode: code,
      serviceId: service.id,
      serviceCode: service.code,
      serviceName: service.name,
      serviceDescription: service.description,
      cityName: cityName,
      areaId: areaId,
      areaLabel: areaLabelById(areaId),
      customerId: currentCustomer?.id ?? 'demo',
      customerName: currentCustomer?.name ?? 'Demo Customer',
      vendorId: slot.vendorId,
      vendorName: slot.vendorName,
      status: 'CONFIRMED',
      mode: mode,
      tier: tier,
      slotStart: slot.slotStart,
      durationMinutes: service.durationMinutes,
      bufferMinutes: service.bufferMinutes,
      amountInr: amount,
      addressLine: addressLine,
      propertyType: propertyType,
      landmark: landmark,
      contactMobile: contactMobile,
      accessNotes: accessNotes,
      instructions: instructions,
      history: ['Visit booked and automatically assigned to ${slot.vendorName}.'],
    );
    bookings.insert(0, record);
    tabIndex = 1;
    bookingStatusFilter = 'active';
    _emit();
    showNotice(
      '${record.bookingCode} confirmed for ${GumboxCopy.formatDateTimeIst(record.slotStart)}.',
    );
    return record;
  }

  Future<List<AvailableSlotMatch>> fetchLiveAvailability({
    required ServiceItem service,
    required int areaId,
    required String mode,
    required String tier,
    DateTime? slotStart,
  }) async {
    if (!isLiveApi) return const [];
    try {
      final rows = await api.fetchAvailability(
        serviceId: service.id,
        areaId: areaId,
        mode: mode,
        tier: tier,
        slotStartIso: slotStart?.toUtc().toIso8601String(),
      );
      return rows
          .map((r) => AvailableSlotMatch(
                slotStart: DateTime.tryParse((r['slot_start'] ?? '').toString()) ??
                    DateTime.now(),
                vendorId: (r['vendor_id'] ?? '').toString(),
                vendorName: (r['vendor_name'] ?? 'Assigned vendor').toString(),
                amountInr: (((r['amount_minor'] as num?) ?? 0) / 100).round(),
              ))
          .toList();
    } on GumboxApiException catch (e) {
      showNotice(e.message);
      return const [];
    }
  }

  Future<void> refreshBookingDetail(BookingRecord booking) async {
    if (!isLiveApi) return;
    try {
      final d = await api.fetchBookingDetail(booking.id);
      booking.status = (d['status'] ?? booking.status).toString();
      booking.version = (d['version'] as num?)?.toInt() ?? booking.version;
      booking.payeeMode = (d['payee_mode'] ?? booking.payeeMode).toString();
      final pStatus = (d['payment_status'] ?? '').toString();
      if (pStatus == 'CAPTURED') booking.paid = true;
      final events = ((d['events'] as List?) ?? []).cast<Map<String, dynamic>>();
      if (events.isNotEmpty) {
        booking.history
          ..clear()
          ..addAll(events.map((e) {
            final type = (e['event_type'] ?? '').toString();
            final note = (e['note'] ?? '').toString();
            return note.isNotEmpty ? '$type Â· $note' : type;
          }));
      }
      _emit();
    } on GumboxApiException catch (e) {
      showNotice(e.message);
    }
  }

  Future<void> refreshPaymentStatus(String intentId, BookingRecord booking) async {
    if (!isLiveApi) return;
    try {
      final p = await api.fetchPayment(intentId);
      final receipt = p['receipt'] as Map<String, dynamic>?;
      if (receipt != null) {
        booking.paymentReference = receipt['public_reference']?.toString();
      }
      if (p['status'] == 'CAPTURED') {
        booking.paid = true;
      }
      final attempts = ((p['attempts'] as List?) ?? []).cast<Map<String, dynamic>>();
      booking.transactions
        ..clear()
        ..addAll(attempts.map((a) => BookingTransaction(
              id: (a['id'] ?? '').toString(),
              kind: (p['purpose'] ?? 'Service').toString(),
              amountInr: (((p['amount_minor'] as num?) ?? 0) / 100).round(),
              gateway: (a['gateway'] ?? '').toString(),
              method: (a['method'] ?? '').toString(),
              status: (a['status'] ?? '').toString(),
              at: DateTime.tryParse((a['created_at'] ?? '').toString()) ??
                  DateTime.now(),
            )));
      _emit();
      showNotice('Payment status refreshed: ${p['status']}.');
    } on GumboxApiException catch (e) {
      showNotice(e.message);
    }
  }

  Future<void> rescheduleBooking({
    required BookingRecord booking,
    required ServiceItem service,
    required int areaId,
    required String mode,
    required AvailableSlotMatch slot,
  }) async {
    if (isLiveApi) {
      try {
        final quote = await api.createBookingQuote(
          serviceId: service.id,
          areaId: areaId,
          mode: mode,
          tier: booking.tier,
          slotStartIso:
              mode == 'LATER' ? slot.slotStart.toUtc().toIso8601String() : null,
        );
        await api.rescheduleBooking(
          bookingId: booking.id,
          version: booking.version,
          quoteToken: quote['quote_token'].toString(),
        );
        await refreshBookings();
        showNotice('Visit rescheduled.');
      } on GumboxApiException catch (e) {
        showNotice(e.message);
      }
      return;
    }
    booking.areaId = areaId;
    booking.areaLabel = areaLabelById(areaId);
    booking.mode = mode;
    booking.slotStart = slot.slotStart;
    booking.vendorId = slot.vendorId;
    booking.vendorName = slot.vendorName;
    booking.status = 'CONFIRMED';
    booking.history.add(
      'Visit rescheduled and assigned to ${slot.vendorName}.',
    );
    _emit();
    showNotice('Visit rescheduled.');
  }

  Future<void> cancelBooking(BookingRecord booking, String reason) async {
    if (isLiveApi) {
      try {
        await api.cancelBooking(
          bookingId: booking.id,
          version: booking.version,
          reason: reason,
        );
        await refreshBookings();
        showNotice('Booking cancelled.');
      } on GumboxApiException catch (e) {
        showNotice(e.message);
      }
      return;
    }

    booking.status = 'CANCELLED';
    booking.history.add('Booking cancelled by customer. $reason');
    if (booking.paid && !booking.refunded) {
      final amount = booking.totalInr;
      booking.refunded = true;
      if (booking.extra?.status == 'PAID') booking.extra!.status = 'REFUNDED';
      if (booking.extra?.status == 'PENDING') booking.extra!.status = 'DECLINED';
      booking.transactions.insert(
        0,
        BookingTransaction(
          id: _txId('REF'),
          kind: 'Refund',
          amountInr: amount,
          gateway: booking.gateway ?? 'Demo',
          status: 'Refunded',
          at: DateTime.now(),
        ),
      );
      booking.history
          .add('Demo refund of ${GumboxCopy.formatRupee(amount)}. $reason');
    }
    _emit();
    showNotice('Booking cancelled.');
  }

  Future<void> processBookingPayment({
    required BookingRecord booking,
    required String gateway,
    required String method,
    required String simulatedResult, // Success | Failed | Cancelled
  }) async {
    if (isLiveApi) {
      try {
        final checkout = await api.createPaymentCheckout(
          purpose: 'BOOKING',
          targetId: booking.id,
          gateway: gateway.toUpperCase(),
          method: method.toUpperCase().replaceAll(' ', '_'),
        );
        await api.mockCapturePayment(checkout['attempt_id'].toString());
        booking.paymentReference = checkout['intent_id']?.toString();
        await refreshPaymentStatus(checkout['intent_id'].toString(), booking);
        await refreshBookings();
        showNotice('Payment captured via mock staging endpoint.');
      } on GumboxApiException catch (e) {
        showNotice(e.message);
      }
      return;
    }

    final status = simulatedResult == 'Success' ? 'Paid' : simulatedResult;
    final tx = BookingTransaction(
      id: _txId('TXN'),
      kind: 'Service',
      amountInr: booking.amountInr,
      gateway: gateway,
      method: method,
      status: status,
      at: DateTime.now(),
    );
    booking.transactions.insert(0, tx);
    booking.history.add('Service payment ${status.toLowerCase()} Â· ${tx.id}');
    if (status == 'Paid') {
      booking.paid = true;
      booking.refunded = false;
      booking.gateway = gateway;
      booking.paymentMethod = method;
      booking.paymentReference = tx.id;
      showNotice('Service payment recorded.');
    } else {
      showNotice(
        'Payment ${status.toLowerCase()}. Select Success to try again.',
      );
    }
    _emit();
  }

  Future<void> transitionJob(BookingRecord booking, String targetStatus) async {
    if (isLiveApi) {
      try {
        await api.transitionBooking(
          bookingId: booking.id,
          version: booking.version,
          targetStatus: targetStatus,
        );
        await refreshBookings();
        showNotice('${GumboxCopy.statusNames[targetStatus]}.');
      } on GumboxApiException catch (e) {
        showNotice(e.message);
      }
      return;
    }

    booking.status = targetStatus;
    final msg = switch (targetStatus) {
      'EN_ROUTE' => 'Vendor is on the way.',
      'IN_PROGRESS' => 'Vendor started the visit.',
      'COMPLETED' => 'Vendor completed the visit.',
      _ => 'Status updated.',
    };
    booking.history.add(msg);
    _emit();
    showNotice('${GumboxCopy.statusNames[targetStatus]}.');
  }

  Future<void> requestExtraCharge({
    required BookingRecord booking,
    required int amountInr,
    required String reasonCode,
  }) async {
    if (isLiveApi) {
      try {
        await api.requestExtraCharge(
          bookingId: booking.id,
          version: booking.version,
          amountMinor: amountInr * 100,
          reasonCode: reasonCode,
        );
        await refreshBookings();
        showNotice('Extra charge sent to customer for approval.');
      } on GumboxApiException catch (e) {
        showNotice(e.message);
      }
      return;
    }

    booking.extra = BookingExtra(
      id: _txId('EXT'),
      amountInr: amountInr,
      reasonCode: reasonCode,
      status: 'PENDING',
    );
    booking.history.add('Vendor requested approval for an extra charge.');
    _emit();
    showNotice('Extra charge sent to customer for approval.');
  }

  Future<void> payExtraCharge({
    required BookingRecord booking,
    required String gateway,
    required String method,
    required String simulatedResult,
  }) async {
    if (booking.extra == null) return;
    if (isLiveApi) {
      try {
        await api.decideExtraCharge(
          extraId: booking.extra!.id,
          decision: 'APPROVED',
        );
        final checkout = await api.createPaymentCheckout(
          purpose: 'EXTRA',
          targetId: booking.extra!.id,
          gateway: gateway.toUpperCase(),
          method: method.toUpperCase().replaceAll(' ', '_'),
        );
        await api.mockCapturePayment(checkout['attempt_id'].toString());
        await refreshBookings();
        showNotice('Extra charge paid.');
      } on GumboxApiException catch (e) {
        showNotice(e.message);
      }
      return;
    }

    final status = simulatedResult == 'Success' ? 'Paid' : simulatedResult;
    final tx = BookingTransaction(
      id: _txId('TXN'),
      kind: 'Extra charge',
      amountInr: booking.extra!.amountInr,
      gateway: gateway,
      method: method,
      status: status,
      at: DateTime.now(),
    );
    booking.transactions.insert(0, tx);
    booking.history.add('Extra charge payment ${status.toLowerCase()} Â· ${tx.id}');
    if (status == 'Paid') {
      booking.extra!.status = 'PAID';
      showNotice('Extra charge paid.');
    } else {
      showNotice(
        'Payment ${status.toLowerCase()}. Select Success to try again.',
      );
    }
    _emit();
  }

  Future<void> declineExtraCharge(BookingRecord booking) async {
    if (booking.extra == null) return;
    if (isLiveApi) {
      try {
        await api.decideExtraCharge(
          extraId: booking.extra!.id,
          decision: 'DECLINED',
        );
        await refreshBookings();
        showNotice('Extra charge declined.');
      } on GumboxApiException catch (e) {
        showNotice(e.message);
      }
      return;
    }
    booking.extra!.status = 'DECLINED';
    booking.history.add('Customer declined the extra charge.');
    _emit();
    showNotice('Extra charge declined.');
  }

  Future<void> rateBooking(BookingRecord booking, int score) async {
    if (isLiveApi) {
      try {
        await api.rateBooking(bookingId: booking.id, score: score);
        await refreshBookings();
        showNotice('Rating submitted.');
      } on GumboxApiException catch (e) {
        showNotice(e.message);
      }
      return;
    }

    booking.rating = score;
    booking.history.add('Customer submitted a $score/5 rating.');
    _emit();
    showNotice('Rating submitted.');
  }

}
