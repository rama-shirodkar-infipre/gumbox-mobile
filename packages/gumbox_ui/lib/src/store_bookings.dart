part of 'store.dart';

extension GumboxStoreBookings on GumboxStore {
  Future<List<AvailableSlotMatch>> fetchLiveAvailability({
    required ServiceItem service,
    required int areaId,
    required String mode,
    required String tier,
    DateTime? slotStart,
  }) async {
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
                slotStart:
                    DateTime.tryParse((r['slot_start'] ?? '').toString()) ??
                        DateTime.now(),
                vendorId: (r['vendor_id'] ?? '').toString(),
                vendorName: (r['vendor_name'] ?? 'Assigned vendor').toString(),
                amountInr: (((r['amount_minor'] as num?) ?? 0) / 100).round(),
                vendorAvgRating: (r['vendor_avg_rating'] as num?)?.toDouble(),
                vendorReviewCount:
                    (r['vendor_review_count'] as num?)?.toInt() ?? 0,
              ))
          .toList();
    } on GumboxApiException catch (e) {
      showNotice(e.message);
      return const [];
    }
  }

  Future<VendorPublicProfile?> fetchVendorPublicProfile(String vendorId) async {
    try {
      final raw = await api.fetchVendorPublicProfile(vendorId);
      return VendorPublicProfile.fromJson(raw);
    } on GumboxApiException catch (e) {
      showNotice(e.message);
      return null;
    }
  }

  Future<BookingQuote?> createBookingQuotePreview({
    required ServiceItem service,
    required int areaId,
    required String mode,
    required String tier,
    DateTime? slotStart,
  }) async {
    isLoading = true;
    _emit();
    try {
      final raw = await api.createBookingQuote(
        serviceId: service.id,
        areaId: areaId,
        mode: mode,
        tier: tier,
        slotStartIso:
            mode == 'LATER' ? slotStart?.toUtc().toIso8601String() : null,
      );
      return BookingQuote.fromJson(raw);
    } on GumboxApiException catch (e) {
      showNotice(e.message);
      return null;
    } finally {
      isLoading = false;
      _emit();
    }
  }

  Future<BookingRecord?> confirmBookingWithQuote({
    required BookingQuote quote,
    required int areaId,
    required String addressLine,
    required String propertyType,
    required String contactMobile,
    String landmark = '',
    String accessNotes = '',
    String instructions = '',
  }) async {
    if (quote.isExpired) {
      showNotice('Your quote expired. Please refresh the quote.');
      return null;
    }
    isLoading = true;
    _emit();
    try {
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
        quoteToken: quote.quoteToken,
        addressId: addressId,
        serviceInstructions: instructions,
        idempotencyKey: _uuidV4(),
      );
      await refreshBookings();
      tabIndex = 1;
      bookingStatusFilter = 'active';
      showNotice('Booking confirmed.');
      return bookings.firstOrNull;
    } on GumboxApiException catch (e) {
      showNotice(e.message);
      return null;
    } finally {
      isLoading = false;
      _emit();
    }
  }

  Future<BookingRecord?> findOrFetchBooking(String publicId) async {
    final local = bookings.where((b) => b.id == publicId).firstOrNull;
    if (local != null) {
      await refreshBookingDetail(local);
      return local;
    }
    await refreshBookings();
    final afterRefresh = bookings.where((b) => b.id == publicId).firstOrNull;
    if (afterRefresh != null) {
      await refreshBookingDetail(afterRefresh);
    }
    return afterRefresh;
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
      bookingStatusFilter = 'active';
      showNotice('Booking confirmed.');
      return bookings.firstOrNull;
    } on GumboxApiException catch (e) {
      showNotice(e.message);
      return null;
    } finally {
      isLoading = false;
      _emit();
    }
  }

  Future<void> refreshBookingDetail(BookingRecord booking) async {
    try {
      final d = await api.fetchBookingDetail(booking.id);
      booking.status = (d['status'] ?? booking.status).toString();
      booking.version = (d['version'] as num?)?.toInt() ?? booking.version;
      booking.payeeMode = (d['payee_mode'] ?? booking.payeeMode).toString();
      if (d['slot_start'] != null) {
        booking.slotStart = _parseUtcDateTime(d['slot_start']);
      }
      if ((d['city_name'] ?? '').toString().isNotEmpty) {
        booking.cityName = d['city_name'].toString();
      }
      if ((d['area_label'] ?? '').toString().isNotEmpty) {
        booking.areaLabel = d['area_label'].toString();
      }
      if (d['vendor_id'] != null && !isVendor) {
        booking.vendorId = d['vendor_id'].toString();
      }
      if (d['vendor_name'] != null) {
        booking.vendorName = d['vendor_name'].toString();
      }
      if (d['vendor_avg_rating'] != null) {
        booking.vendorAvgRating = (d['vendor_avg_rating'] as num).toDouble();
      }
      if (d['vendor_review_count'] != null) {
        booking.vendorReviewCount = (d['vendor_review_count'] as num).toInt();
      }
      if ((d['address_line'] ?? '').toString().isNotEmpty) {
        booking.addressLine = d['address_line'].toString();
      }
      if ((d['landmark'] ?? '').toString().isNotEmpty) {
        booking.landmark = d['landmark'].toString();
      }
      if ((d['access_notes'] ?? '').toString().isNotEmpty) {
        booking.accessNotes = d['access_notes'].toString();
      }
      if ((d['contact_mobile'] ?? '').toString().isNotEmpty) {
        booking.contactMobile = d['contact_mobile'].toString();
      }
      if ((d['service_instructions'] ?? '').toString().isNotEmpty) {
        booking.instructions = d['service_instructions'].toString();
      }
      final pStatus = (d['payment_status'] ?? '').toString().toUpperCase();
      booking.paid = pStatus == 'CAPTURED';
      if (d['rating'] != null) {
        booking.rating = (d['rating'] as num).toInt();
      }
      booking.extra = _parseBookingExtra(d['extra']);
      final events =
          ((d['events'] as List?) ?? []).cast<Map<String, dynamic>>();
      if (events.isNotEmpty) {
        booking.history
          ..clear()
          ..addAll(events.map((e) {
            final type = (e['event_type'] ?? '').toString();
            final note = (e['note'] ?? '').toString();
            return note.isNotEmpty ? '$type · $note' : type;
          }));
      }
      _emit();
    } on GumboxApiException catch (e) {
      showNotice(e.message);
    }
  }

  Future<void> refreshPaymentStatus(
    String intentId,
    BookingRecord booking,
  ) async {
    try {
      final p = await api.fetchPayment(intentId);
      final receipt = p['receipt'] as Map<String, dynamic>?;
      if (receipt != null) {
        booking.paymentReference = receipt['public_reference']?.toString();
      }
      if (p['status'] == 'CAPTURED') {
        booking.paid = true;
      }
      final attempts =
          ((p['attempts'] as List?) ?? []).cast<Map<String, dynamic>>();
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
      showNotice('Payment status: ${p['status']}.');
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
        idempotencyKey: _uuidV4(),
      );
      await refreshBookings();
      showNotice('Visit rescheduled.');
    } on GumboxApiException catch (e) {
      showNotice(e.message);
    }
  }

  Future<void> cancelBooking(BookingRecord booking, String reason) async {
    try {
      await api.cancelBooking(
        bookingId: booking.id,
        version: booking.version,
        reason: reason,
        idempotencyKey: _uuidV4(),
      );
      await refreshBookings();
      showNotice('Booking cancelled.');
    } on GumboxApiException catch (e) {
      showNotice(e.message);
    }
  }

  Future<void> processBookingPayment({
    required BookingRecord booking,
    required String gateway,
    required String method,
    String mockOutcome = 'CAPTURE', // CAPTURE / FAIL / CANCEL
  }) async {
    try {
      final checkout = await api.createPaymentCheckout(
        purpose: 'BOOKING',
        targetId: booking.id,
        gateway: gateway.toUpperCase(),
        method: method.toUpperCase().replaceAll(' ', '_'),
        idempotencyKey: _uuidV4(),
      );
      final attemptId = checkout['attempt_id'].toString();
      await _completeMockPayment(attemptId, mockOutcome);
      final intentId = checkout['intent_id']?.toString();
      if (intentId != null && intentId.isNotEmpty) {
        booking.paymentReference = intentId;
        await refreshPaymentStatus(intentId, booking);
      }
      await refreshBookings();
      showNotice(_mockOutcomeNotice(mockOutcome, 'Payment completed.'));
    } on GumboxApiException catch (e) {
      showNotice(e.message);
    }
  }

  Future<void> transitionJob(
    BookingRecord booking,
    String targetStatus, {
    String? note,
  }) async {
    try {
      await api.transitionBooking(
        bookingId: booking.id,
        version: booking.version,
        targetStatus: targetStatus,
        note: note,
      );
      await refreshBookings();
      showNotice('${GumboxCopy.statusNames[targetStatus]}.');
    } on GumboxApiException catch (e) {
      showNotice(e.message);
    }
  }

  Future<void> requestExtraCharge({
    required BookingRecord booking,
    required int amountInr,
    required String reasonCode,
    String? notes,
  }) async {
    try {
      await api.requestExtraCharge(
        bookingId: booking.id,
        version: booking.version,
        amountMinor: amountInr * 100,
        reasonCode: reasonCode,
        notes: notes,
      );
      await refreshBookings();
      showNotice('Extra charge sent to customer for approval.');
    } on GumboxApiException catch (e) {
      showNotice(e.message);
    }
  }

  Future<void> payExtraCharge({
    required BookingRecord booking,
    required String gateway,
    required String method,
    String mockOutcome = 'CAPTURE',
  }) async {
    if (booking.extra == null) return;
    try {
      if (booking.extra!.status == 'PENDING') {
        await api.decideExtraCharge(
          extraId: booking.extra!.id,
          decision: 'APPROVED',
        );
      }
      final checkout = await api.createPaymentCheckout(
        purpose: 'EXTRA',
        targetId: booking.extra!.id,
        gateway: gateway.toUpperCase(),
        method: method.toUpperCase().replaceAll(' ', '_'),
        idempotencyKey: _uuidV4(),
      );
      await _completeMockPayment(checkout['attempt_id'].toString(), mockOutcome);
      await refreshBookings();
      showNotice(_mockOutcomeNotice(mockOutcome, 'Extra charge paid.'));
    } on GumboxApiException catch (e) {
      showNotice(e.message);
    }
  }

  Future<void> declineExtraCharge(BookingRecord booking) async {
    if (booking.extra == null) return;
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
  }

  Future<void> rateBooking(
    BookingRecord booking,
    int score, {
    String? comment,
  }) async {
    try {
      await api.rateBooking(
        bookingId: booking.id,
        score: score,
        comment: comment,
      );
      await refreshBookings();
      showNotice('Rating submitted.');
    } on GumboxApiException catch (e) {
      showNotice(e.message);
    }
  }
}

String _uuidV4() {
  final rng = Random();
  String hex(int len) =>
      List.generate(len, (_) => rng.nextInt(16).toRadixString(16)).join();
  return '${hex(8)}-${hex(4)}-4${hex(3)}-a${hex(3)}-${hex(12)}';
}
