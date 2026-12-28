/// Exact copy, labels, and lookup maps mirrored from Gumbox_UI_Source.
class GumboxCopy {
  GumboxCopy._();

  static const Map<String, String> helpCopy = {
    'landing':
        'Open the Customer app to book a service, the Vendor app to manage jobs, or sign in to the admin workspace to review activity.',
    'login':
        'Use your Gumbox account credentials to connect to the live API, or use the demo sign-in to preview all screens with sample data.',
    'customer/home':
        'Choose Book now for the next available visit within two hours, or Book for later to pick a date and time. Your booking confirms as soon as a vendor is matched.',
    'customer/bookings':
        'Open a confirmed booking to view the visit, reschedule it or make a payment. Use the booking filter to find completed visits.',
    'customer/plans':
        'Registration is free. Plus is optional and applies its discount when you choose a Premium service.',
    'customer/more':
        'Open your bookings, membership, saved addresses or notifications, or sign out of the app.',
    'customer/register':
        'Create a free customer account with your name, mobile number, email and pilot city.',
    'vendor/home':
        'Keep your availability current. The app assigns confirmed jobs during your working hours and reserves the visit time.',
    'vendor/jobs':
        'Booked jobs appear as confirmed. Mark On the way, start the visit and record completion after you finish the work.',
    'vendor/services':
        'Propose separate Regular and Premium prices. Approved rates apply to new quotes.',
    'vendor/earnings':
        'Direct payments appear as vendor collections. For Gumbox collections, completed jobs enter the payout queue.',
    'vendor/profile':
        'Set your coverage and block unavailable slots. The match requires a relevant category, an eligible PIN, and availability.',
    'vendor/subscriptions':
        'Choose a billing duration and tier. Pay Gumbox to activate or renew your plan.',
    'vendor/register':
        'Enter your business details, coverage, payout account and verification documents. Reviewers verify your profile before approval.',
    'vendor/application':
        'Read the review history and any reason for rejection. You can correct a rejected application and submit it again.',
    'vendor/more':
        'Open services, earnings, subscriptions or your application. Sign out from this screen.',
  };

  static const Map<String, String> documentTypes = {
    'IDENTITY': 'Owner or representative ID',
    'PAN': 'PAN proof',
    'ADDRESS': 'Business or operating address proof',
    'BANK': 'Bank account proof',
    'REGISTRATION': 'Business registration proof',
    'GST': 'GST registration proof',
    'LICENCE': 'Trade licence or qualification',
  };

  static const List<String> requiredBaseDocs = [
    'IDENTITY',
    'PAN',
    'ADDRESS',
    'BANK',
  ];

  static const Map<String, String> statusNames = {
    'UNMATCHED': 'Needs scheduling',
    'CONFIRMED': 'Confirmed',
    'EN_ROUTE': 'On the way',
    'IN_PROGRESS': 'In progress',
    'COMPLETED': 'Completed',
    'REJECTED': 'Declined',
    'CANCELLED': 'Cancelled',
    'NO_SHOW': 'No show',
  };

  static const Map<String, String> routingLabels = {
    'PLATFORM': 'Gumbox collects and settles',
    'DIRECT': 'Vendor collects directly',
  };

  static const List<String> weekDays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const List<String> legacySlots = [
    '9:00 AM',
    '11:00 AM',
    '2:00 PM',
    '4:00 PM',
  ];

  static const List<(String code, String label)> extraReasons = [
    ('PART', 'Replacement part'),
    ('LABOUR', 'Additional labour'),
    ('ADDITIONAL_SCOPE', 'Additional surface or fixture'),
  ];

  static const List<(int months, String label)> vendorTerms = [
    (1, 'Monthly'),
    (3, 'Quarterly'),
    (12, 'Annual'),
  ];

  static const List<(int months, String label)> customerTerms = [
    (1, 'Monthly'),
    (12, 'Annual'),
  ];

  static const List<String> propertyTypes = [
    'HOME',
    'APARTMENT',
    'OFFICE',
    'SHOP',
  ];

  static String formatPropertyType(String value) {
    return switch (value.toUpperCase()) {
      'HOME' => 'Home',
      'APARTMENT' => 'Apartment',
      'OFFICE' => 'Office',
      'SHOP' => 'Shop',
      _ => value,
    };
  }

  static String formatExtraReason(String code) {
    return switch (code.toUpperCase()) {
      'PART' => 'Replacement part',
      'LABOUR' => 'Additional labour',
      'ADDITIONAL_SCOPE' => 'Additional surface or fixture',
      _ => code,
    };
  }

  static String formatRupee(num amount) {
    final rounded = amount.round();
    final negative = rounded < 0;
    final digits = rounded.abs().toString();
    if (digits.length <= 3) {
      return '${negative ? '-' : ''}₹$digits';
    }
    final last3 = digits.substring(digits.length - 3);
    final rest = digits.substring(0, digits.length - 3);
    final buf = StringBuffer();
    for (var i = 0; i < rest.length; i++) {
      final posFromEnd = rest.length - i;
      buf.write(rest[i]);
      if (posFromEnd > 1 && posFromEnd.isOdd) {
        buf.write(',');
      }
    }
    return '${negative ? '-' : ''}₹$buf,$last3';
  }

  static String formatDate(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final ist = dt.toUtc().add(const Duration(hours: 5, minutes: 30));
    return '${ist.day} ${months[ist.month - 1]} ${ist.year}';
  }

  static String formatDateTimeIst(DateTime dt) {
    final ist = dt.toUtc().add(const Duration(hours: 5, minutes: 30));
    final date = formatDate(dt);
    final time = formatTime12(ist.hour, ist.minute);
    return '$date, $time IST';
  }

  static String formatTime12(int hour24, int minute) {
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    return '$hour12:${minute.toString().padLeft(2, '0')} $period';
  }

  static String formatTime12Ist(DateTime dt) {
    final ist = dt.toUtc().add(const Duration(hours: 5, minutes: 30));
    return formatTime12(ist.hour, ist.minute);
  }

  static String formatLocalTime12(String hhmm) {
    final parts = hhmm.trim().split(':');
    if (parts.length < 2) return hhmm;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return hhmm;
    return formatTime12(h, m);
  }

  static String formatDateKey(DateTime dt) {
    final ist = dt.toUtc().add(const Duration(hours: 5, minutes: 30));
    return '${ist.year.toString().padLeft(4, '0')}-'
        '${ist.month.toString().padLeft(2, '0')}-'
        '${ist.day.toString().padLeft(2, '0')}';
  }
}
