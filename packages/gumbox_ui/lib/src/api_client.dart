import 'dart:convert';
import 'package:http/http.dart' as http;

class GumboxApiException implements Exception {
  GumboxApiException({
    required this.message,
    this.statusCode,
    this.code,
    this.requestId,
    this.fields = const {},
  });

  final String message;
  final int? statusCode;
  final String? code;
  final String? requestId;
  final Map<String, List<String>> fields;

  String? firstFieldError(String name) {
    final list = fields[name];
    return (list != null && list.isNotEmpty) ? list.first : null;
  }

  static String friendlyMessage(String? code, String fallback) {
    return switch (code?.toUpperCase()) {
      'SLOT_TAKEN' => 'That time slot was just booked. Please pick another slot.',
      'QUOTE_EXPIRED' => 'Your quote expired. Tap Review quote to refresh pricing.',
      'VENDOR_INELIGIBLE' => 'This vendor is no longer eligible for the selected slot.',
      'INVALID_TRANSITION' => 'This action is no longer valid for the current booking status.',
      'PAYMENT_PENDING' => 'A payment attempt is already pending. Refresh status before retrying.',
      'ATTEMPT_REVIEW' => 'This payment is under review. Please wait for confirmation.',
      'DOCUMENT_REJECTED' => 'One or more documents were rejected. Please upload replacements.',
      'DOCUMENT_REQUIRED' => 'Please attach all required verification documents.',
      'PRICE_CHANGED' => 'The price has changed. Please refresh and review before continuing.',
      'RATE_REVIEW_PENDING' => 'A rate proposal for this service is already pending review.',
      _ => fallback,
    };
  }

  @override
  String toString() => message;
}

/// Complete client for the Customer & Vendor routes exposed by gumbox-be (`/api/v1`).
class GumboxApiClient {
  GumboxApiClient({
    String? baseUrl,
    http.Client? client,
  })  : baseUrl = (baseUrl ?? defaultBaseUrl()).replaceAll(RegExp(r'/+$'), ''),
        _client = client ?? http.Client();

  String baseUrl;
  final http.Client _client;
  String? token;
  void Function()? onUnauthorized;

  static const _envUrl = String.fromEnvironment('GUMBOX_API_URL');

  static const defaultHost = 'http://127.0.0.1:8001/api/v1';

  static String defaultBaseUrl() {
    if (_envUrl.isNotEmpty) return _envUrl;
    return defaultHost;
  }

  void updateBaseUrl(String value) {
    final trimmed = value.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.isNotEmpty) {
      baseUrl = trimmed;
    }
  }

  Map<String, String> _headers({String? idempotencyKey}) => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null && token!.isNotEmpty) 'Authorization': 'Bearer $token',
        if (idempotencyKey != null && idempotencyKey.isNotEmpty)
          'Idempotency-Key': idempotencyKey,
      };

  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    String? idempotencyKey,
  }) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    final req = http.Request(method, uri)..headers.addAll(_headers(idempotencyKey: idempotencyKey));
    if (body != null) {
      req.body = jsonEncode(body);
    }

    http.StreamedResponse streamed;
    try {
      streamed = await _client.send(req).timeout(const Duration(seconds: 12));
    } catch (e) {
      throw GumboxApiException(
        message: 'Could not reach Gumbox API ($baseUrl). Check that Laravel is running and this device can access port 8001.',
      );
    }

    final response = await http.Response.fromStream(streamed);
    final requestId = response.headers['x-request-id'];
    if (response.statusCode == 204 || response.body.trim().isEmpty) {
      if (response.statusCode >= 400) {
        throw GumboxApiException(
          message: 'Request failed (${response.statusCode}).',
          statusCode: response.statusCode,
          requestId: requestId,
        );
      }
      return null;
    }

    Map<String, dynamic> json;
    try {
      final decoded = jsonDecode(response.body);
      json = decoded is Map<String, dynamic> ? decoded : {'data': decoded};
    } catch (_) {
      throw GumboxApiException(
        message: 'Unexpected response (${response.statusCode}).',
        statusCode: response.statusCode,
        requestId: requestId,
      );
    }

    if (response.statusCode >= 400) {
      if (response.statusCode == 401 &&
          token != null &&
          token!.isNotEmpty &&
          path != '/auth/login') {
        onUnauthorized?.call();
      }
      final error = json['error'];
      String message = 'Request failed (${response.statusCode}).';
      String? code;
      final fields = <String, List<String>>{};
      if (error is Map<String, dynamic>) {
        message = (error['message'] ?? message).toString();
        code = error['code']?.toString();
        final rawFields = error['fields'];
        if (rawFields is Map) {
          rawFields.forEach((k, v) {
            if (v is List) {
              fields[k.toString()] = v.map((e) => e.toString()).toList();
            }
          });
        }
      } else if (json['message'] != null) {
        message = json['message'].toString();
        final errors = json['errors'];
        if (errors is Map && errors.isNotEmpty) {
          errors.forEach((k, v) {
            if (v is List) {
              fields[k.toString()] = v.map((e) => e.toString()).toList();
            }
          });
          final first = errors.values.first;
          if (first is List && first.isNotEmpty) {
            message = first.first.toString();
          }
        }
      }
      throw GumboxApiException(
        message: GumboxApiException.friendlyMessage(code, message),
        statusCode: response.statusCode,
        code: code,
        requestId: requestId,
        fields: fields,
      );
    }
    return json['data'] ?? json;
  }

  // ---- Public Catalogue ----
  Future<bool> healthCheck() async {
    try {
      await _request('GET', '/health');
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> fetchCities() async {
    final data = await _request('GET', '/cities');
    return (data as List).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> fetchServiceAreas(int cityId, {String? pin}) async {
    final data = await _request(
      'GET',
      '/service-areas',
      query: {
        'city_id': cityId.toString(),
        if (pin != null && pin.isNotEmpty) 'pin': pin,
      },
    );
    return (data as List).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> fetchCategories() async {
    final data = await _request('GET', '/categories');
    return (data as List).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> fetchServices({int? categoryId, String? query}) async {
    final data = await _request(
      'GET',
      '/services',
      query: {
        if (categoryId != null) 'category_id': categoryId.toString(),
        if (query != null && query.isNotEmpty) 'query': query,
      },
    );
    return (data as List).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> fetchServiceDetail(
    int serviceId, {
    int? cityId,
  }) async {
    return await _request(
      'GET',
      '/services/$serviceId',
      query: {if (cityId != null) 'city_id': cityId.toString()},
    ) as Map<String, dynamic>;
  }

  Future<void> forgotPassword(String email) async {
    await _request(
      'POST',
      '/auth/password/forgot',
      body: {'email': email.trim()},
    );
  }

  Future<void> resetPassword({
    required String email,
    required String resetToken,
    required String newPassword,
  }) async {
    await _request(
      'POST',
      '/auth/password/reset',
      body: {
        'email': email.trim(),
        'reset_token': resetToken.trim(),
        'new_password': newPassword,
      },
    );
  }

  // ---- Auth & Profile ----
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
    required String deviceName,
  }) async {
    final data = await _request(
      'POST',
      '/auth/login',
      body: {
        'email': email,
        'password': password,
        'device_name': deviceName,
      },
    ) as Map<String, dynamic>;
    token = data['token']?.toString();
    return data;
  }

  Future<Map<String, dynamic>> registerCustomer({
    required String displayName,
    required String email,
    required String mobileE164,
    required String password,
    required int cityId,
    String termsVersion = 'v1',
  }) async {
    return await _request(
      'POST',
      '/auth/register/customer',
      body: {
        'display_name': displayName,
        'email': email,
        'mobile': mobileE164,
        'password': password,
        'city_id': cityId,
        'terms_version': termsVersion,
      },
    ) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> registerVendor({
    required String displayName,
    required String email,
    required String mobileE164,
    required String password,
    String termsVersion = 'v1',
  }) async {
    return await _request(
      'POST',
      '/auth/register/vendor',
      body: {
        'display_name': displayName,
        'email': email,
        'mobile': mobileE164,
        'password': password,
        'terms_version': termsVersion,
      },
    ) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> fetchMe() async {
    return await _request('GET', '/me') as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateMe({
    String? displayName,
    bool? notificationOptIn,
  }) async {
    return await _request(
      'PATCH',
      '/me',
      body: {
        if (displayName != null) 'display_name': displayName,
        if (notificationOptIn != null) 'notification_opt_in': notificationOptIn,
      },
    ) as Map<String, dynamic>;
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _request(
      'POST',
      '/auth/change-password',
      body: {
        'current_password': currentPassword,
        'new_password': newPassword,
      },
    );
  }

  Future<void> logout() async {
    try {
      await _request('POST', '/auth/logout');
    } finally {
      token = null;
    }
  }

  // ---- Customer Addresses ----
  Future<List<Map<String, dynamic>>> fetchAddresses() async {
    final data = await _request('GET', '/me/addresses');
    return (data as List).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> createAddress(Map<String, dynamic> payload) async {
    return await _request('POST', '/me/addresses', body: payload)
        as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateAddress(int id, Map<String, dynamic> payload) async {
    return await _request('PATCH', '/me/addresses/$id', body: payload)
        as Map<String, dynamic>;
  }

  // ---- Bookings ----
  Future<List<Map<String, dynamic>>> fetchAvailability({
    required int serviceId,
    required int areaId,
    required String mode,
    required String tier,
    String? slotStartIso,
  }) async {
    final data = await _request(
      'GET',
      '/availability',
      query: {
        'service_id': serviceId.toString(),
        'area_id': areaId.toString(),
        'mode': mode,
        'tier': tier,
        if (slotStartIso != null) 'slot_start': slotStartIso,
      },
    );
    return (data as List).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> createBookingQuote({
    required int serviceId,
    required int areaId,
    required String mode,
    required String tier,
    String? slotStartIso,
  }) async {
    return await _request(
      'POST',
      '/booking-quotes',
      body: {
        'service_id': serviceId,
        'area_id': areaId,
        'mode': mode,
        'tier': tier,
        if (slotStartIso != null) 'slot_start': slotStartIso,
      },
    ) as Map<String, dynamic>;
  }

  Future<List<Map<String, dynamic>>> fetchBookings() async {
    final data = await _request('GET', '/bookings');
    return (data as List).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> fetchBookingDetail(String publicId) async {
    return await _request('GET', '/bookings/$publicId') as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createBooking({
    required String quoteToken,
    required int addressId,
    String? serviceInstructions,
    String? idempotencyKey,
  }) async {
    return await _request(
      'POST',
      '/bookings',
      body: {
        'quote_token': quoteToken,
        'address_id': addressId,
        if (serviceInstructions != null && serviceInstructions.isNotEmpty)
          'service_instructions': serviceInstructions,
      },
      idempotencyKey: idempotencyKey,
    ) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> cancelBooking({
    required String bookingId,
    required int version,
    required String reason,
    String? idempotencyKey,
  }) async {
    return await _request(
      'POST',
      '/bookings/$bookingId/cancel',
      body: {'version': version, 'reason': reason},
      idempotencyKey: idempotencyKey,
    ) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> rescheduleBooking({
    required String bookingId,
    required int version,
    required String quoteToken,
    String? idempotencyKey,
  }) async {
    return await _request(
      'POST',
      '/bookings/$bookingId/reschedule',
      body: {'version': version, 'quote_token': quoteToken},
      idempotencyKey: idempotencyKey,
    ) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> transitionBooking({
    required String bookingId,
    required int version,
    required String targetStatus,
    String? note,
  }) async {
    return await _request(
      'POST',
      '/bookings/$bookingId/transitions',
      body: {
        'version': version,
        'target_status': targetStatus,
        if (note != null && note.isNotEmpty) 'note': note,
      },
    ) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> requestExtraCharge({
    required String bookingId,
    required int version,
    required int amountMinor,
    required String reasonCode,
    String? notes,
  }) async {
    return await _request(
      'POST',
      '/bookings/$bookingId/extra-charges',
      body: {
        'version': version,
        'amount_minor': amountMinor,
        'reason_code': reasonCode,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      },
    ) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> decideExtraCharge({
    required String extraId,
    required String decision,
  }) async {
    return await _request(
      'POST',
      '/extras/$extraId/decision',
      body: {'decision': decision},
    ) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> rateBooking({
    required String bookingId,
    required int score,
    String? comment,
  }) async {
    return await _request(
      'POST',
      '/bookings/$bookingId/rating',
      body: {
        'score': score,
        if (comment != null && comment.isNotEmpty) 'comment': comment,
      },
    ) as Map<String, dynamic>;
  }

  // ---- Vendor ----
  Future<List<Map<String, dynamic>>> fetchVendors() async {
    final data = await _request('GET', '/vendors');
    return (data as List).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> fetchVendorDetail(String vendorId) async {
    return await _request('GET', '/vendors/$vendorId') as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> fetchVendorPublicProfile(String vendorId) async {
    return await _request('GET', '/vendors/$vendorId/public-profile')
        as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createVendor(Map<String, dynamic> payload) async {
    return await _request('POST', '/vendors', body: payload)
        as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateVendorApplication(
    String vendorId,
    Map<String, dynamic> payload,
  ) async {
    return await _request('PATCH', '/vendors/$vendorId/application', body: payload)
        as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> fetchVendorCoverage(String vendorId) async {
    return await _request('GET', '/vendors/$vendorId/coverage')
        as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateVendorCoverage({
    required String vendorId,
    required int expectedVersion,
    required List<int> areaIds,
    required List<int> serviceIds,
  }) async {
    return await _request(
      'PATCH',
      '/vendors/$vendorId/coverage',
      body: {
        'expected_version': expectedVersion,
        'area_ids': areaIds,
        'service_ids': serviceIds,
      },
    ) as Map<String, dynamic>;
  }

  Future<List<Map<String, dynamic>>> fetchVendorDocuments(String vendorId) async {
    final data = await _request('GET', '/vendors/$vendorId/documents');
    return (data as List).cast<Map<String, dynamic>>();
  }

  Future<List<int>> downloadVendorDocument({
    required String vendorId,
    required int documentId,
  }) async {
    final uri = Uri.parse('$baseUrl/vendors/$vendorId/documents/$documentId');
    final response = await _client.get(
      uri,
      headers: {
        if (token != null && token!.isNotEmpty) 'Authorization': 'Bearer $token',
      },
    ).timeout(const Duration(seconds: 20));
    if (response.statusCode >= 400) {
      throw GumboxApiException(
        message: 'Could not download document (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }
    return response.bodyBytes;
  }

  Future<Map<String, dynamic>> uploadVendorDocument({
    required String vendorId,
    required String kind,
    required String fileName,
    required List<int> bytes,
  }) async {
    final uri = Uri.parse('$baseUrl/vendors/$vendorId/documents');
    final request = http.MultipartRequest('POST', uri)
      ..headers.addAll({
        'Accept': 'application/json',
        if (token != null && token!.isNotEmpty) 'Authorization': 'Bearer $token',
      })
      ..fields['kind'] = kind
      ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: fileName));
    final streamed = await _client.send(request).timeout(const Duration(seconds: 20));
    final response = await http.Response.fromStream(streamed);
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 400) {
      throw GumboxApiException(
        message: (decoded['error']?['message'] ?? decoded['message'] ?? 'Upload failed.').toString(),
        statusCode: response.statusCode,
      );
    }
    return decoded['data'] as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> submitVendorApplication({
    required String vendorId,
    required int expectedVersion,
    String declarationVersion = 'v1',
  }) async {
    return await _request(
      'POST',
      '/vendors/$vendorId/application/submit',
      body: {
        'expected_version': expectedVersion,
        'declaration_version': declarationVersion,
      },
    ) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> fetchVendorAvailability(String vendorId) async {
    return await _request('GET', '/vendors/$vendorId/availability')
        as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateVendorAvailability({
    required String vendorId,
    bool? isOnline,
    List<Map<String, dynamic>>? hours,
    List<Map<String, dynamic>>? blackouts,
  }) async {
    return await _request(
      'PATCH',
      '/vendors/$vendorId/availability',
      body: {
        if (isOnline != null) 'is_online': isOnline,
        if (hours != null) 'hours': hours,
        if (blackouts != null) 'blackouts': blackouts,
      },
    ) as Map<String, dynamic>;
  }

  Future<List<Map<String, dynamic>>> fetchVendorJobs(String vendorId, {String? status}) async {
    final data = await _request(
      'GET',
      '/vendors/$vendorId/jobs',
      query: {if (status != null) 'status': status},
    );
    return (data as List).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> fetchVendorEarnings(String vendorId) async {
    final data = await _request('GET', '/vendors/$vendorId/earnings');
    return (data as List).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> fetchVendorRateRequests(String vendorId) async {
    final data = await _request('GET', '/vendors/$vendorId/rate-requests');
    return (data as List).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> createVendorRateRequest({
    required String vendorId,
    required int serviceId,
    required int regularMinor,
    required int premiumMinor,
  }) async {
    return await _request(
      'POST',
      '/vendors/$vendorId/rate-requests',
      body: {
        'service_id': serviceId,
        'regular_minor': regularMinor,
        'premium_minor': premiumMinor,
      },
    ) as Map<String, dynamic>;
  }

  // ---- Subscriptions & Payments ----
  Future<List<Map<String, dynamic>>> fetchPlans({String? vendorId}) async {
    final data = await _request(
      'GET',
      '/plans',
      query: {if (vendorId != null) 'vendor_id': vendorId},
    );
    return (data as List).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> fetchMySubscriptions() async {
    final data = await _request('GET', '/me/subscriptions');
    return (data as List).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> createSubscriptionOrder({
    required int planPriceId,
    String? vendorId,
    bool acknowledgeImmediateTierChange = false,
    String? idempotencyKey,
  }) async {
    return await _request(
      'POST',
      '/subscription-orders',
      body: {
        'plan_price_id': planPriceId,
        if (vendorId != null) 'vendor_id': vendorId,
        if (acknowledgeImmediateTierChange)
          'acknowledge_immediate_tier_change': true,
      },
      idempotencyKey: idempotencyKey,
    ) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createPaymentCheckout({
    required String purpose, // BOOKING / EXTRA / SUBSCRIPTION
    required String targetId,
    required String gateway, // CASHFREE / RAZORPAY
    required String method, // UPI / CARD / NET_BANKING
    String? idempotencyKey,
  }) async {
    return await _request(
      'POST',
      '/payments/checkout',
      body: {
        'purpose': purpose,
        'target_id': targetId,
        'gateway': gateway,
        'method': method,
      },
      idempotencyKey: idempotencyKey,
    ) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> fetchPayment(String intentId) async {
    return await _request('GET', '/payments/$intentId') as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> mockCapturePayment(String attemptId) async {
    return await _request('POST', '/payments/mock/$attemptId/capture')
        as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> mockFailPayment(String attemptId) async {
    return await _request('POST', '/payments/mock/$attemptId/fail')
        as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> mockCancelPayment(String attemptId) async {
    return await _request('POST', '/payments/mock/$attemptId/cancel')
        as Map<String, dynamic>;
  }

  // ---- Notifications ----
  Future<List<Map<String, dynamic>>> fetchNotifications() async {
    final data = await _request('GET', '/me/notifications');
    return (data as List).cast<Map<String, dynamic>>();
  }

  Future<void> markNotificationRead(int id) async {
    await _request('POST', '/me/notifications/$id/read');
  }
}
