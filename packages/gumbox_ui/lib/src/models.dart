class PilotCity {
  PilotCity({
    required this.id,
    required this.code,
    required this.name,
    this.timeZone = 'Asia/Kolkata',
  });

  final int id;
  final String code;
  final String name;
  final String timeZone;

  factory PilotCity.fromJson(Map<String, dynamic> json) => PilotCity(
        id: (json['id'] as num).toInt(),
        code: (json['code'] ?? json['name'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        timeZone: (json['time_zone'] ?? 'Asia/Kolkata').toString(),
      );
}

class ServiceArea {
  ServiceArea({
    required this.id,
    required this.cityId,
    required this.name,
    required this.pin,
    this.active = true,
  });

  final int id;
  final int cityId;
  final String name;
  final String pin;
  final bool active;

  String get label => '$name · $pin';

  factory ServiceArea.fromJson(Map<String, dynamic> json) => ServiceArea(
        id: (json['id'] as num).toInt(),
        cityId: (json['city_id'] as num).toInt(),
        name: (json['name'] ?? '').toString(),
        pin: (json['pin'] ?? '').toString(),
        active: json['is_active'] == null ? true : json['is_active'] == true || json['is_active'] == 1,
      );
}

class ServiceItem {
  ServiceItem({
    required this.id,
    required this.code,
    required this.category,
    required this.categoryId,
    required this.name,
    required this.description,
    required this.durationMinutes,
    this.bufferMinutes = 15,
    this.allowImmediate = true,
    this.active = true,
    required this.ratesByCity,
  });

  final int id;
  final String code;
  final String category;
  final int categoryId;
  final String name;
  final String description;
  final int durationMinutes;
  final int bufferMinutes;
  final bool allowImmediate;
  final bool active;

  /// cityName -> (regularInr, premiumInr)
  final Map<String, (int regular, int premium)> ratesByCity;

  (int regular, int premium)? ratesFor(String cityName) =>
      ratesByCity[cityName] ?? ratesByCity.values.firstOrNull;

  ServiceItem copyWith({
    int? bufferMinutes,
    Map<String, (int regular, int premium)>? ratesByCity,
  }) =>
      ServiceItem(
        id: id,
        code: code,
        category: category,
        categoryId: categoryId,
        name: name,
        description: description,
        durationMinutes: durationMinutes,
        bufferMinutes: bufferMinutes ?? this.bufferMinutes,
        allowImmediate: allowImmediate,
        active: active,
        ratesByCity: ratesByCity ?? this.ratesByCity,
      );

  factory ServiceItem.fromJson(
    Map<String, dynamic> json, {
    String? categoryName,
    Map<String, (int, int)>? fallbackRates,
  }) {
    final code = (json['code'] ?? 'grid').toString().toLowerCase();
    return ServiceItem(
      id: (json['id'] as num).toInt(),
      code: code,
      categoryId: (json['category_id'] as num?)?.toInt() ?? 0,
      category: categoryName ?? (json['category_name'] ?? 'Service').toString(),
      name: (json['name'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 60,
      bufferMinutes: (json['buffer_minutes'] as num?)?.toInt() ?? 15,
      allowImmediate: json['allow_immediate'] == null
          ? true
          : json['allow_immediate'] == true || json['allow_immediate'] == 1,
      active: json['is_active'] == null
          ? true
          : json['is_active'] == true || json['is_active'] == 1,
      ratesByCity: fallbackRates ?? const {},
    );
  }
}

class CustomerAddress {
  CustomerAddress({
    required this.id,
    required this.label,
    required this.areaId,
    required this.addressLine,
    required this.propertyType,
    this.landmark = '',
    this.contactName = '',
    required this.contactMobile,
    this.accessNotes = '',
    this.active = true,
  });

  final int id;
  final String label;
  final int areaId;
  final String addressLine;
  final String propertyType;
  final String landmark;
  final String contactName;
  final String contactMobile;
  final String accessNotes;
  final bool active;

  factory CustomerAddress.fromJson(Map<String, dynamic> json) =>
      CustomerAddress(
        id: (json['id'] as num).toInt(),
        label: (json['label'] ?? 'Home').toString(),
        areaId: (json['area_id'] as num).toInt(),
        addressLine: (json['address_line'] ?? '').toString(),
        propertyType: (json['property_type'] ?? 'HOME').toString(),
        landmark: (json['landmark'] ?? '').toString(),
        contactName: (json['contact_name'] ?? '').toString(),
        contactMobile: (json['contact_mobile'] ?? '').toString(),
        accessNotes: (json['access_notes'] ?? '').toString(),
        active: json['is_active'] == null
            ? true
            : json['is_active'] == true || json['is_active'] == 1,
      );
}

class CustomerProfile {
  CustomerProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.mobile,
    required this.cityName,
    this.cityId,
    this.active = true,
    this.membershipEnd,
    this.notificationOptIn = true,
  });

  final String id;
  final String name;
  final String email;
  final String mobile;
  final String cityName;
  final int? cityId;
  final bool active;
  final DateTime? membershipEnd;
  final bool notificationOptIn;

  bool get hasPlus =>
      membershipEnd != null && membershipEnd!.isAfter(DateTime.now());
}

class VendorBlackout {
  VendorBlackout({
    required this.startAt,
    required this.endAt,
    this.reason = '',
    this.resourceId,
  });

  final DateTime startAt;
  final DateTime endAt;
  final String reason;
  final int? resourceId;

  Map<String, dynamic> toApiJson() => {
        'start_at': startAt.toUtc().toIso8601String(),
        'end_at': endAt.toUtc().toIso8601String(),
        if (resourceId != null) 'resource_id': resourceId,
        if (reason.trim().isNotEmpty) 'reason': reason.trim(),
      };
}

class VendorSchedule {
  VendorSchedule({
    this.startLocal = '08:00',
    this.endLocal = '20:00',
    List<int>? isoWeekdays,
    this.allowImmediate = true,
    List<String>? blackouts,
    List<VendorBlackout>? blackoutItems,
  })  : isoWeekdays = isoWeekdays ?? [1, 2, 3, 4, 5, 6, 7],
        blackouts = blackouts ?? [],
        blackoutItems = blackoutItems ?? [];

  final String startLocal;
  final String endLocal;
  /// ISO weekdays: 1 = Monday .. 7 = Sunday
  final List<int> isoWeekdays;
  final bool allowImmediate;
  final List<String> blackouts;
  final List<VendorBlackout> blackoutItems;

  VendorSchedule copyWith({
    String? startLocal,
    String? endLocal,
    List<int>? isoWeekdays,
    bool? allowImmediate,
    List<String>? blackouts,
    List<VendorBlackout>? blackoutItems,
  }) =>
      VendorSchedule(
        startLocal: startLocal ?? this.startLocal,
        endLocal: endLocal ?? this.endLocal,
        isoWeekdays: isoWeekdays ?? List<int>.from(this.isoWeekdays),
        allowImmediate: allowImmediate ?? this.allowImmediate,
        blackouts: blackouts ?? List<String>.from(this.blackouts),
        blackoutItems: blackoutItems ?? List<VendorBlackout>.from(this.blackoutItems),
      );
}

class VendorDocumentItem {
  VendorDocumentItem({
    this.id,
    required this.kind,
    required this.fileName,
    this.scanStatus = 'PENDING',
    this.isSample = false,
    this.bytes,
  });

  final int? id;
  final String kind;
  final String fileName;
  final String scanStatus;
  final bool isSample;
  final List<int>? bytes;
}

class VendorProfile {
  VendorProfile({
    required this.id,
    required this.name,
    required this.cityName,
    required this.primaryAreaId,
    required this.coverageAreaIds,
    required this.serviceIds,
    required this.tier,
    required this.vendorType,
    this.legalEntity = 'INDIVIDUAL',
    this.ownerName = '',
    this.email = '',
    this.mobile = '',
    this.operatingAddress = '',
    this.operatingPin = '',
    this.experienceYears = 0,
    this.teamSize = 1,
    this.description = '',
    this.languages = 'English',
    this.licenceNumber = '',
    this.registrationNumber = '',
    this.website = '',
    this.pan = '',
    this.gstin = '',
    this.bankName = '',
    this.accountHolder = '',
    this.accountLast4 = '',
    this.ifsc = '',
    this.reviewStatus = 'DRAFT',
    this.reviewReason = '',
    this.applicationVersion = 1,
    this.isOnline = false,
    this.isActive = true,
    this.subscriptionEnd,
    VendorSchedule? schedule,
    List<String>? blockedSlots,
    List<String>? history,
    Map<String, VendorDocumentItem>? documents,
  })  : schedule = schedule ?? VendorSchedule(),
        blockedSlots = blockedSlots ?? [],
        history = history ?? ['Application submitted'],
        documents = documents ?? {};

  final String id;
  String name;
  String cityName;
  int primaryAreaId;
  List<int> coverageAreaIds;
  List<int> serviceIds;
  String tier; // REGULAR / PREMIUM
  String vendorType; // PROFESSIONAL / AGENCY
  String legalEntity;
  String ownerName;
  String email;
  String mobile;
  String operatingAddress;
  String operatingPin;
  int experienceYears;
  int teamSize;
  String description;
  String languages;
  String licenceNumber;
  String registrationNumber;
  String website;
  String pan;
  String gstin;
  String bankName;
  String accountHolder;
  String accountLast4;
  String ifsc;
  String reviewStatus; // DRAFT / PENDING / APPROVED / CHANGES_REQUESTED
  String reviewReason;
  int applicationVersion;
  bool isOnline;
  bool isActive;
  DateTime? subscriptionEnd;
  VendorSchedule schedule;
  List<String> blockedSlots;
  List<String> history;
  Map<String, VendorDocumentItem> documents;

  bool get isApproved => reviewStatus == 'APPROVED' && isActive;
  bool get hasActiveSubscription =>
      subscriptionEnd != null && subscriptionEnd!.isAfter(DateTime.now());
  bool get isSchedulable => isApproved && isOnline && hasActiveSubscription;
  String get displayType =>
      vendorType == 'AGENCY' ? 'Agency' : 'Professional';
  String get displayTier => tier == 'PREMIUM' ? 'Premium' : 'Regular';
}

class VendorRateRequest {
  VendorRateRequest({
    required this.id,
    required this.vendorId,
    required this.serviceId,
    required this.regularInr,
    required this.premiumInr,
    required this.status,
    this.reason = '',
  });

  final String id;
  final String vendorId;
  final int serviceId;
  final int regularInr;
  final int premiumInr;
  String status; // PENDING / APPROVED / REJECTED
  final String reason;
}

class BookingExtra {
  BookingExtra({
    required this.id,
    required this.amountInr,
    required this.reasonCode,
    required this.status,
    this.notes = '',
  });

  final String id;
  final int amountInr;
  final String reasonCode;
  String status; // PENDING / APPROVED / PAID / DECLINED / REFUNDED
  final String notes;
}

class BookingTransaction {
  BookingTransaction({
    required this.id,
    required this.kind,
    required this.amountInr,
    required this.gateway,
    this.method = '',
    required this.status,
    required this.at,
  });

  final String id;
  final String kind;
  final int amountInr;
  final String gateway;
  final String method;
  final String status;
  final DateTime at;
}

class BookingRecord {
  BookingRecord({
    required this.id,
    required this.bookingCode,
    required this.serviceId,
    required this.serviceCode,
    required this.serviceName,
    required this.serviceDescription,
    required this.cityName,
    required this.areaId,
    required this.areaLabel,
    required this.customerId,
    required this.customerName,
    this.vendorId,
    this.vendorName,
    this.vendorAvgRating,
    this.vendorReviewCount = 0,
    required this.status,
    required this.mode,
    required this.tier,
    required this.slotStart,
    required this.durationMinutes,
    this.bufferMinutes = 15,
    required this.amountInr,
    this.payeeMode = 'PLATFORM',
    this.commissionPct = 0,
    this.paid = false,
    this.refunded = false,
    this.gateway,
    this.paymentMethod,
    this.paymentReference,
    this.payoutBatch,
    this.addressLine = '',
    this.propertyType = 'HOME',
    this.landmark = '',
    this.contactMobile = '',
    this.accessNotes = '',
    this.instructions = '',
    this.extra,
    this.rating,
    this.version = 1,
    List<BookingTransaction>? transactions,
    List<String>? history,
  })  : transactions = transactions ?? [],
        history = history ?? [];

  final String id;
  final String bookingCode;
  final int serviceId;
  final String serviceCode;
  final String serviceName;
  final String serviceDescription;
  String cityName;
  int areaId;
  String areaLabel;
  final String customerId;
  final String customerName;
  String? vendorId;
  String? vendorName;
  double? vendorAvgRating;
  int vendorReviewCount;
  String status; // UNMATCHED / CONFIRMED / EN_ROUTE / IN_PROGRESS / COMPLETED / CANCELLED / REJECTED / NO_SHOW
  String mode; // NOW / LATER
  String tier; // REGULAR / PREMIUM
  DateTime slotStart;
  final int durationMinutes;
  final int bufferMinutes;
  int amountInr;
  String payeeMode; // PLATFORM / DIRECT
  int commissionPct;
  bool paid;
  bool refunded;
  String? gateway;
  String? paymentMethod;
  String? paymentReference;
  String? payoutBatch;
  String addressLine;
  String propertyType;
  String landmark;
  String contactMobile;
  String accessNotes;
  String instructions;
  BookingExtra? extra;
  int? rating;
  int version;
  final List<BookingTransaction> transactions;
  final List<String> history;

  bool get isDirect => payeeMode == 'DIRECT';
  bool get isActive =>
      const ['CONFIRMED', 'EN_ROUTE', 'IN_PROGRESS', 'UNMATCHED'].contains(status);
  bool get needsPayment =>
      (!paid || (refunded && status != 'COMPLETED')) &&
      const ['CONFIRMED', 'EN_ROUTE', 'IN_PROGRESS', 'COMPLETED']
          .contains(status);

  int get totalInr =>
      amountInr + (extra != null && extra!.status == 'PAID' ? extra!.amountInr : 0);

  int get commissionInr =>
      (isDirect || refunded) ? 0 : (totalInr * commissionPct / 100).round();

  int get vendorNetInr => refunded ? 0 : totalInr - commissionInr;

  String get paidLabel =>
      isDirect ? 'Paid directly to vendor' : 'Paid to Gumbox';

  String get settlementLabel {
    if (refunded) return 'Refunded';
    if (isDirect) return 'Direct to vendor';
    if (payoutBatch != null && payoutBatch!.isNotEmpty) return payoutBatch!;
    if (status == 'UNMATCHED') return 'Held for reassignment';
    return status == 'COMPLETED' ? 'Next weekly run' : 'Held until completion';
  }
}

class SubscriptionRecord {
  SubscriptionRecord({
    required this.id,
    this.customerId,
    this.vendorId,
    required this.planLabel,
    required this.tier,
    required this.termMonths,
    required this.amountInr,
    required this.gateway,
    this.method = '',
    required this.status,
    required this.startAt,
    required this.endAt,
    required this.createdAt,
  });

  final String id;
  final String? customerId;
  final String? vendorId;
  final String planLabel;
  final String tier;
  final int termMonths;
  final int amountInr;
  final String gateway;
  final String method;
  final String status;
  final DateTime startAt;
  final DateTime endAt;
  final DateTime createdAt;
}

class PlanPriceOption {
  PlanPriceOption({
    required this.id,
    required this.planCode,
    required this.termMonths,
    required this.amountMinor,
    this.discountMinor = 0,
  });

  final int id;
  final String planCode;
  final int termMonths;
  final int amountMinor;
  final int discountMinor;

  int get netInr => ((amountMinor - discountMinor) / 100).round();

  factory PlanPriceOption.fromJson(Map<String, dynamic> json) =>
      PlanPriceOption(
        id: (json['id'] as num).toInt(),
        planCode: (json['plan_code'] ?? '').toString(),
        termMonths: (json['term_months'] as num).toInt(),
        amountMinor: (json['amount_minor'] as num).toInt(),
        discountMinor: (json['discount_minor'] as num?)?.toInt() ?? 0,
      );
}

class NotificationItem {
  NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    this.targetType,
    this.targetPublicId,
    this.readAt,
    required this.createdAt,
  });

  final int id;
  final String title;
  final String message;
  final String? targetType;
  final String? targetPublicId;
  DateTime? readAt;
  final DateTime createdAt;

  bool get isUnread => readAt == null;

  factory NotificationItem.fromJson(Map<String, dynamic> json) =>
      NotificationItem(
        id: (json['id'] as num).toInt(),
        title: (json['title'] ?? '').toString(),
        message: (json['message'] ?? '').toString(),
        targetType: json['target_type']?.toString(),
        targetPublicId: json['target_public_id']?.toString(),
        readAt: json['read_at'] == null
            ? null
            : DateTime.tryParse(json['read_at'].toString()),
        createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ??
            DateTime.now(),
      );
}

class AvailableSlotMatch {
  AvailableSlotMatch({
    required this.slotStart,
    required this.vendorId,
    required this.vendorName,
    required this.amountInr,
    this.vendorAvgRating,
    this.vendorReviewCount = 0,
  });

  final DateTime slotStart;
  final String vendorId;
  final String vendorName;
  final int amountInr;
  final double? vendorAvgRating;
  final int vendorReviewCount;
}

class VendorEarningRow {
  VendorEarningRow({
    required this.bookingId,
    required this.bookingCode,
    required this.quoteInr,
    required this.collectionMode,
    required this.paymentStatus,
    this.netInr,
    this.settlementStatus,
  });

  final String bookingId;
  final String bookingCode;
  final int quoteInr;
  final String collectionMode;
  final String paymentStatus;
  final int? netInr;
  final String? settlementStatus;

  bool get isDirect => collectionMode.toUpperCase() == 'DIRECT';

  int get displayNetInr => netInr ?? quoteInr;

  String get payoutLabel {
    if (settlementStatus != null && settlementStatus!.isNotEmpty) {
      return settlementStatus!;
    }
    return isDirect ? 'Direct to vendor' : 'Next weekly run';
  }

  factory VendorEarningRow.fromJson(Map<String, dynamic> json) =>
      VendorEarningRow(
        bookingId: (json['booking_id'] ?? '').toString(),
        bookingCode: (json['booking_code'] ?? '').toString(),
        quoteInr: (((json['quote_minor'] as num?) ?? 0) / 100).round(),
        collectionMode: (json['collection_mode'] ?? 'PLATFORM').toString(),
        paymentStatus: (json['payment_status'] ?? 'DUE').toString(),
        netInr: json['net_minor'] == null
            ? null
            : ((json['net_minor'] as num) / 100).round(),
        settlementStatus: json['settlement_status']?.toString(),
      );
}

class BookingQuote {
  BookingQuote({
    required this.quoteToken,
    required this.expiresAt,
    required this.vendorId,
    required this.vendorName,
    this.vendorAvgRating,
    this.vendorReviewCount = 0,
    required this.slotStart,
    required this.baseInr,
    required this.discountInr,
    required this.totalInr,
    required this.payeeMode,
  });

  final String quoteToken;
  final DateTime expiresAt;
  final String vendorId;
  final String vendorName;
  final double? vendorAvgRating;
  final int vendorReviewCount;
  final DateTime slotStart;
  final int baseInr;
  final int discountInr;
  final int totalInr;
  final String payeeMode;

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  int get secondsRemaining {
    final diff = expiresAt.difference(DateTime.now()).inSeconds;
    return diff > 0 ? diff : 0;
  }

  String get payeeLabel => payeeMode.toUpperCase() == 'DIRECT'
      ? 'Direct to vendor (0% commission)'
      : 'Gumbox';

  factory BookingQuote.fromJson(Map<String, dynamic> json) => BookingQuote(
        quoteToken: (json['quote_token'] ?? '').toString(),
        expiresAt: DateTime.tryParse((json['expires_at'] ?? '').toString()) ??
            DateTime.now().add(const Duration(minutes: 2)),
        vendorId: (json['vendor_id'] ?? '').toString(),
        vendorName: (json['vendor_name'] ?? 'Assigned vendor').toString(),
        vendorAvgRating: (json['vendor_avg_rating'] as num?)?.toDouble(),
        vendorReviewCount:
            (json['vendor_review_count'] as num?)?.toInt() ?? 0,
        slotStart: DateTime.tryParse((json['slot_start'] ?? '').toString()) ??
            DateTime.now(),
        baseInr: (((json['base_minor'] as num?) ?? 0) / 100).round(),
        discountInr: (((json['discount_minor'] as num?) ?? 0) / 100).round(),
        totalInr: (((json['total_minor'] as num?) ?? 0) / 100).round(),
        payeeMode: (json['payee_mode'] ?? 'PLATFORM').toString(),
      );
}

class VendorReviewItem {
  VendorReviewItem({
    required this.score,
    required this.comment,
    required this.serviceName,
    required this.customerName,
    this.createdAt,
  });

  final int score;
  final String comment;
  final String serviceName;
  final String customerName;
  final DateTime? createdAt;

  factory VendorReviewItem.fromJson(Map<String, dynamic> json) =>
      VendorReviewItem(
        score: (json['score'] as num?)?.toInt() ?? 0,
        comment: (json['comment'] ?? '').toString(),
        serviceName: (json['service_name'] ?? 'Service').toString(),
        customerName: (json['customer_name'] ?? 'Customer').toString(),
        createdAt: json['created_at'] == null
            ? null
            : DateTime.tryParse(json['created_at'].toString()),
      );
}

class VendorPublicProfile {
  VendorPublicProfile({
    required this.id,
    required this.businessName,
    required this.vendorType,
    required this.experienceYears,
    required this.teamSize,
    required this.description,
    required this.languages,
    this.website,
    required this.cityName,
    required this.areaLabel,
    required this.isOnline,
    required this.completedJobs,
    this.avgRating,
    required this.reviewCount,
    required this.ratingBreakdown,
    required this.services,
    required this.reviews,
  });

  final String id;
  final String businessName;
  final String vendorType;
  final int experienceYears;
  final int teamSize;
  final String description;
  final String languages;
  final String? website;
  final String cityName;
  final String areaLabel;
  final bool isOnline;
  final int completedJobs;
  final double? avgRating;
  final int reviewCount;
  final Map<int, int> ratingBreakdown;
  final List<String> services;
  final List<VendorReviewItem> reviews;

  String get displayType =>
      vendorType.toUpperCase() == 'AGENCY' ? 'Agency' : 'Professional';

  factory VendorPublicProfile.fromJson(Map<String, dynamic> json) {
    final rawBreakdown =
        (json['rating_breakdown'] as Map?)?.cast<String, dynamic>() ?? {};
    final breakdown = <int, int>{};
    for (var s = 5; s >= 1; s--) {
      breakdown[s] = (rawBreakdown['$s'] as num?)?.toInt() ?? 0;
    }
    return VendorPublicProfile(
      id: (json['id'] ?? '').toString(),
      businessName: (json['business_name'] ?? 'Vendor').toString(),
      vendorType: (json['vendor_type'] ?? 'PROFESSIONAL').toString(),
      experienceYears: (json['experience_years'] as num?)?.toInt() ?? 0,
      teamSize: (json['team_size'] as num?)?.toInt() ?? 1,
      description: (json['description'] ?? '').toString(),
      languages: (json['languages'] ?? '').toString(),
      website: json['website']?.toString(),
      cityName: (json['city_name'] ?? '').toString(),
      areaLabel: (json['area_label'] ?? '').toString(),
      isOnline: json['is_online'] == true,
      completedJobs: (json['completed_jobs'] as num?)?.toInt() ?? 0,
      avgRating: (json['avg_rating'] as num?)?.toDouble(),
      reviewCount: (json['review_count'] as num?)?.toInt() ?? 0,
      ratingBreakdown: breakdown,
      services: ((json['services'] as List?) ?? [])
          .map((e) => e.toString())
          .toList(),
      reviews: ((json['reviews'] as List?) ?? [])
          .cast<Map<String, dynamic>>()
          .map(VendorReviewItem.fromJson)
          .toList(),
    );
  }
}
