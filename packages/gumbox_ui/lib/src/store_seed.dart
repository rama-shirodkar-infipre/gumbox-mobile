part of 'store.dart';

extension _GumboxStoreSeed on GumboxStore {
  // ---- Seed exact Gumbox_UI_Source demo data ----
  void _seedDemoData() {
    cities = [
      PilotCity(id: 1, code: 'GOA', name: 'Goa'),
      PilotCity(id: 2, code: 'BLR', name: 'Bengaluru'),
    ];
    areas = [
      ServiceArea(id: 1, cityId: 1, name: 'Panaji', pin: '403001'),
      ServiceArea(id: 2, cityId: 1, name: 'Porvorim', pin: '403521'),
      ServiceArea(id: 3, cityId: 1, name: 'Margao', pin: '403601'),
      ServiceArea(id: 4, cityId: 2, name: 'Indiranagar', pin: '560038'),
      ServiceArea(id: 5, cityId: 2, name: 'Koramangala', pin: '560034'),
      ServiceArea(id: 6, cityId: 2, name: 'Whitefield', pin: '560066'),
    ];
    services = [
      ServiceItem(
        id: 1,
        code: 'ac',
        categoryId: 1,
        category: 'AC service',
        name: 'AC servicing',
        description: 'Filter cleaning and a basic performance check.',
        durationMinutes: 60,
        ratesByCity: const {'Goa': (699, 999), 'Bengaluru': (799, 1099)},
      ),
      ServiceItem(
        id: 2,
        code: 'power',
        categoryId: 2,
        category: 'Electrical',
        name: 'Fan installation',
        description: 'Fit a customer-supplied ceiling fan and test it.',
        durationMinutes: 45,
        ratesByCity: const {'Goa': (349, 499), 'Bengaluru': (449, 599)},
      ),
      ServiceItem(
        id: 3,
        code: 'water',
        categoryId: 3,
        category: 'Plumbing',
        name: 'Leak inspection',
        description: 'Find the source of a leak and review repair options.',
        durationMinutes: 45,
        ratesByCity: const {'Goa': (299, 449), 'Bengaluru': (399, 549)},
      ),
      ServiceItem(
        id: 4,
        code: 'clean',
        categoryId: 4,
        category: 'Cleaning',
        name: 'Bathroom deep clean',
        description: 'Clean tiles, fixtures and other reachable surfaces.',
        durationMinutes: 90,
        ratesByCity: const {'Goa': (549, 749), 'Bengaluru': (649, 849)},
      ),
      ServiceItem(
        id: 5,
        code: 'appliance',
        categoryId: 5,
        category: 'Appliances',
        name: 'Washing machine check',
        description: 'Diagnose common faults and review repair options.',
        durationMinutes: 60,
        ratesByCity: const {'Goa': (399, 549), 'Bengaluru': (499, 649)},
      ),
      ServiceItem(
        id: 6,
        code: 'tools',
        categoryId: 6,
        category: 'Carpentry',
        name: 'Door repair visit',
        description: 'Inspect hinges and fittings and perform minor adjustments.',
        durationMinutes: 60,
        ratesByCity: const {'Goa': (449, 599), 'Bengaluru': (549, 699)},
      ),
      ServiceItem(
        id: 7,
        code: 'pest',
        categoryId: 7,
        category: 'Pest control',
        name: 'Kitchen pest treatment',
        description: 'Target common household pests in one kitchen.',
        durationMinutes: 75,
        ratesByCity: const {'Goa': (799, 1099), 'Bengaluru': (899, 1199)},
      ),
      ServiceItem(
        id: 8,
        code: 'paint',
        categoryId: 8,
        category: 'Painting',
        name: 'Wall touch-up visit',
        description: 'Touch up small marks with customer-supplied paint.',
        durationMinutes: 90,
        ratesByCity: const {'Goa': (599, 799), 'Bengaluru': (699, 899)},
      ),
    ];

    vendorPlanPrices = {
      'Professional': {
        'Regular': [199, 549, 1899],
        'Premium': [399, 1099, 3699],
      },
      'Agency': {
        'Regular': [399, 1099, 3699],
        'Premium': [699, 1899, 6499],
      },
    };
    customerPlusPrices = {1: 149, 12: 799};

    final demoCustomer = CustomerProfile(
      id: 'demo',
      name: 'Demo Customer',
      email: 'vedcustomer@gmail.com',
      mobile: '9000000000',
      cityName: 'Goa',
      cityId: 1,
    );
    customers = [demoCustomer];
    currentCustomer = demoCustomer;
    addresses = [
      CustomerAddress(
        id: 1,
        label: 'Home',
        areaId: 1,
        addressLine: '12 Sample Lane, Panaji',
        propertyType: 'HOME',
        landmark: 'Near Municipal Garden',
        contactMobile: '9000000000',
        accessNotes: 'Use the main entrance.',
      ),
    ];

    final allIds = services.map((s) => s.id).toList();
    final subEnd = DateTime.now().add(const Duration(days: 90));
    vendors = [
      VendorProfile(
        id: 'coastal',
        name: 'Coastal Home Care',
        cityName: 'Goa',
        primaryAreaId: 1,
        coverageAreaIds: [1, 2],
        serviceIds: List.from(allIds),
        tier: 'PREMIUM',
        vendorType: 'AGENCY',
        legalEntity: 'COMPANY',
        email: 'coastal@gumbox.example',
        operatingPin: '403001',
        teamSize: 4,
        isOnline: true,
        subscriptionEnd: subEnd,
        documents: _sampleDocs(true),
        history: ['Sample application submitted', 'Approved by operations'],
      ),
      VendorProfile(
        id: 'konkan',
        name: 'Konkan Fixers',
        cityName: 'Goa',
        primaryAreaId: 2,
        coverageAreaIds: [1, 2, 3],
        serviceIds: List.from(allIds),
        tier: 'REGULAR',
        vendorType: 'PROFESSIONAL',
        email: 'konkan@gumbox.example',
        operatingPin: '403521',
        isOnline: true,
        subscriptionEnd: subEnd,
        documents: _sampleDocs(false),
        history: ['Sample application submitted', 'Approved by operations'],
      ),
      VendorProfile(
        id: 'urban',
        name: 'Urban Fix Collective',
        cityName: 'Bengaluru',
        primaryAreaId: 4,
        coverageAreaIds: [4, 5],
        serviceIds: List.from(allIds),
        tier: 'PREMIUM',
        vendorType: 'AGENCY',
        legalEntity: 'COMPANY',
        email: 'urban@gumbox.example',
        operatingPin: '560038',
        teamSize: 4,
        isOnline: true,
        subscriptionEnd: subEnd,
        documents: _sampleDocs(true),
        history: ['Sample application submitted', 'Approved by operations'],
      ),
      VendorProfile(
        id: 'bright',
        name: 'Bright Home Services',
        cityName: 'Bengaluru',
        primaryAreaId: 5,
        coverageAreaIds: [4, 5, 6],
        serviceIds: List.from(allIds),
        tier: 'REGULAR',
        vendorType: 'PROFESSIONAL',
        email: 'bright@gumbox.example',
        operatingPin: '560034',
        isOnline: true,
        subscriptionEnd: subEnd,
        documents: _sampleDocs(false),
        history: ['Sample application submitted', 'Approved by operations'],
      ),
      VendorProfile(
        id: 'margao',
        name: 'Margao Home Works',
        cityName: 'Goa',
        primaryAreaId: 3,
        coverageAreaIds: [3],
        serviceIds: [2, 3],
        tier: 'REGULAR',
        vendorType: 'PROFESSIONAL',
        email: 'margao@gumbox.example',
        operatingPin: '403601',
        reviewStatus: 'PENDING',
        isOnline: false,
        documents: _sampleDocs(false),
        history: ['Sample application submitted'],
      ),
      VendorProfile(
        id: 'panjimcare',
        name: 'Panjim Cleaning Crew',
        cityName: 'Goa',
        primaryAreaId: 1,
        coverageAreaIds: [1, 2],
        serviceIds: [4, 7],
        tier: 'REGULAR',
        vendorType: 'AGENCY',
        legalEntity: 'COMPANY',
        email: 'panjimcare@gumbox.example',
        operatingPin: '403001',
        teamSize: 4,
        isOnline: false,
        subscriptionEnd: subEnd,
        documents: _sampleDocs(true),
        history: ['Sample application submitted', 'Approved by operations'],
      ),
    ];
    currentVendorId = 'coastal';

    rateRequests = [
      VendorRateRequest(
        id: 'rate-pilot-two',
        vendorId: 'panjimcare',
        serviceId: 4,
        regularInr: 575,
        premiumInr: 775,
        status: 'APPROVED',
      ),
    ];

    final now = DateTime.now();
    bookings = [
      BookingRecord(
        id: 'GBX-1043',
        bookingCode: 'GBX-1043',
        serviceId: 1,
        serviceCode: 'ac',
        serviceName: 'AC servicing',
        serviceDescription: 'Filter cleaning and a basic performance check.',
        cityName: 'Goa',
        areaId: 1,
        areaLabel: 'Panaji Â· 403001',
        customerId: 'demo',
        customerName: 'Demo Customer',
        vendorId: 'coastal',
        vendorName: 'Coastal Home Care',
        status: 'CONFIRMED',
        mode: 'LATER',
        tier: 'REGULAR',
        slotStart: DateTime(now.year, now.month, now.day + 1, 11, 0),
        durationMinutes: 60,
        amountInr: 699,
        addressLine: '12 Sample Lane',
        accessNotes: 'Use the main entrance.',
        history: ['Request received', 'Visit confirmed and assigned.'],
      ),
      BookingRecord(
        id: 'GBX-1042',
        bookingCode: 'GBX-1042',
        serviceId: 4,
        serviceCode: 'clean',
        serviceName: 'Bathroom deep clean',
        serviceDescription: 'Clean tiles, fixtures and other reachable surfaces.',
        cityName: 'Bengaluru',
        areaId: 4,
        areaLabel: 'Indiranagar Â· 560038',
        customerId: 'demo',
        customerName: 'Demo Customer',
        vendorId: 'urban',
        vendorName: 'Urban Fix Collective',
        status: 'CONFIRMED',
        mode: 'LATER',
        tier: 'PREMIUM',
        slotStart: DateTime(now.year, now.month, now.day, 16, 0),
        durationMinutes: 90,
        amountInr: 849,
        paid: true,
        gateway: 'Cashfree',
        history: ['Payment received by Gumbox', 'Visit confirmed and assigned.'],
      ),
      BookingRecord(
        id: 'GBX-1041',
        bookingCode: 'GBX-1041',
        serviceId: 3,
        serviceCode: 'water',
        serviceName: 'Leak inspection',
        serviceDescription: 'Find the source of a leak and review repair options.',
        cityName: 'Goa',
        areaId: 2,
        areaLabel: 'Porvorim Â· 403521',
        customerId: 'demo',
        customerName: 'Demo Customer',
        vendorId: 'coastal',
        vendorName: 'Coastal Home Care',
        status: 'COMPLETED',
        mode: 'LATER',
        tier: 'REGULAR',
        slotStart: DateTime(now.year, now.month, now.day, 9, 0),
        durationMinutes: 45,
        amountInr: 299,
        paid: true,
        gateway: 'Razorpay',
        rating: 5,
        history: ['Payment received by Gumbox', 'Service completed'],
      ),
      BookingRecord(
        id: 'GBX-1045',
        bookingCode: 'GBX-1045',
        serviceId: 4,
        serviceCode: 'clean',
        serviceName: 'Bathroom deep clean',
        serviceDescription: 'Clean tiles, fixtures and other reachable surfaces.',
        cityName: 'Goa',
        areaId: 2,
        areaLabel: 'Porvorim Â· 403521',
        customerId: 'demo',
        customerName: 'Demo Customer',
        vendorId: 'coastal',
        vendorName: 'Coastal Home Care',
        status: 'CONFIRMED',
        mode: 'LATER',
        tier: 'REGULAR',
        slotStart: DateTime(now.year, now.month, now.day, 14, 0),
        durationMinutes: 90,
        amountInr: 549,
        paid: true,
        gateway: 'Cashfree',
        addressLine: '12 Sample Lane',
        history: ['Sample booking created', 'Visit confirmed and assigned.'],
      ),
      BookingRecord(
        id: 'GBX-1055',
        bookingCode: 'GBX-1055',
        serviceId: 5,
        serviceCode: 'appliance',
        serviceName: 'Washing machine check',
        serviceDescription: 'Diagnose common faults and review repair options.',
        cityName: 'Goa',
        areaId: 1,
        areaLabel: 'Panaji Â· 403001',
        customerId: 'demo',
        customerName: 'Demo Customer',
        vendorId: 'coastal',
        vendorName: 'Coastal Home Care',
        status: 'COMPLETED',
        mode: 'LATER',
        tier: 'REGULAR',
        slotStart: DateTime(now.year, now.month, now.day - 1, 16, 0),
        durationMinutes: 60,
        amountInr: 399,
        paid: true,
        gateway: 'Cashfree',
        history: ['Sample booking created', 'Vendor completed the visit.'],
      ),
      BookingRecord(
        id: 'GBX-1044',
        bookingCode: 'GBX-1044',
        serviceId: 8,
        serviceCode: 'paint',
        serviceName: 'Wall touch-up visit',
        serviceDescription: 'Touch up small marks with customer-supplied paint.',
        cityName: 'Goa',
        areaId: 3,
        areaLabel: 'Margao Â· 403601',
        customerId: 'demo',
        customerName: 'Demo Customer',
        vendorId: 'konkan',
        vendorName: 'Konkan Fixers',
        status: 'COMPLETED',
        mode: 'LATER',
        tier: 'PREMIUM',
        slotStart: DateTime(now.year, now.month, now.day - 2, 11, 0),
        durationMinutes: 90,
        amountInr: 799,
        paid: true,
        gateway: 'Razorpay',
        history: ['Sample booking created', 'Vendor completed the visit.'],
      ),
    ];

    subscriptions = [
      SubscriptionRecord(
        id: 'SUB-DEMO-COASTAL',
        vendorId: 'coastal',
        planLabel: 'Premium Â· 3 mo',
        tier: 'Premium',
        termMonths: 3,
        amountInr: 1899,
        gateway: 'Razorpay',
        status: 'Paid',
        startAt: now,
        endAt: subEnd,
        createdAt: now,
      ),
    ];

    notifications = [
      NotificationItem(
        id: 1,
        title: 'Booking confirmed',
        message: 'GBX-1043 (AC servicing) is confirmed with Coastal Home Care.',
        targetType: 'BOOKING',
        targetPublicId: 'GBX-1043',
        createdAt: now.subtract(const Duration(minutes: 40)),
      ),
    ];
  }

  Map<String, VendorDocumentItem> _sampleDocs(bool isAgency) {
    final keys = [
      ...GumboxCopy.requiredBaseDocs,
      if (isAgency) 'REGISTRATION',
    ];
    return {
      for (final k in keys)
        k: VendorDocumentItem(
          kind: k,
          fileName: '${k.toLowerCase()}-demo.pdf',
          scanStatus: 'CLEAN',
          isSample: true,
        ),
    };
  }}

int _minutesFromHm(String hm) {
    final parts = hm.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

DateTime _addMonths(DateTime start, int months) {
    final totalMonths = start.month - 1 + months;
    final year = start.year + totalMonths ~/ 12;
    final month = (totalMonths % 12) + 1;
    final lastDay = DateTime(year, month + 1, 0).day;
    return DateTime(
      year,
      month,
      min(start.day, lastDay),
      start.hour,
      start.minute,
    );
  }

String _txId(String prefix) {
    final rng = Random();
    const chars = 'ABCDEF0123456789';
    final code = List.generate(10, (_) => chars[rng.nextInt(chars.length)]).join();
    return '$prefix-$code';
  }

String _uuidV4() {
    final rng = Random();
    String hex(int len) =>
        List.generate(len, (_) => rng.nextInt(16).toRadixString(16)).join();
    return '${hex(8)}-${hex(4)}-4${hex(3)}-a${hex(3)}-${hex(12)}';
}
