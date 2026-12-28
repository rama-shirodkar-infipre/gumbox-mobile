part of 'booking_sheets.dart';

void showBookingDetailSheet(
  BuildContext context, {
  required GumboxStore store,
  required BookingRecord booking,
}) {
  store.refreshBookingDetail(booking);
  showGumboxSheet<void>(
    context,
    title: booking.serviceName,
    builder: (ctx) => ListenableBuilder(
      listenable: store,
      builder: (ctx, _) {
      final isVendor = store.isVendor;
      final addressDetails = [
        '${GumboxCopy.formatPropertyType(booking.propertyType)} · ${booking.addressLine}',
        if (booking.landmark.isNotEmpty) booking.landmark,
        if (booking.accessNotes.isNotEmpty) booking.accessNotes,
        if (booking.instructions.isNotEmpty) booking.instructions,
      ].join('\n');

      final kvRows = <(String, String)>[
        (
          'Visit',
          '${GumboxCopy.formatDateTimeIst(booking.slotStart)} · ${booking.areaLabel}',
        ),
        (
          'Vendor',
          booking.vendorName == null
              ? 'Unassigned'
              : '${booking.vendorName!}'
                  '${booking.vendorAvgRating != null ? ' · ★ ${booking.vendorAvgRating!.toStringAsFixed(1)} (${booking.vendorReviewCount})' : ''}',
        ),
        if (isVendor) ('Customer', booking.customerName),
        if (booking.addressLine.isNotEmpty) ('Service address', addressDetails),
        if (booking.contactMobile.isNotEmpty)
          ('Contact mobile', booking.contactMobile),
        (
          booking.refunded
              ? 'Payment refunded'
              : (booking.paid ? booking.paidLabel : 'Amount due'),
          '${GumboxCopy.formatRupee(booking.totalInr)}'
              '${booking.gateway != null ? ' · ${booking.gateway}' : ''}'
              '${booking.paymentReference != null ? ' · ${booking.paymentReference}' : ''}',
        ),
      ];

      final actions = <Widget>[];
      if (!isVendor) {
        if (const ['CONFIRMED', 'UNMATCHED'].contains(booking.status)) {
          actions.add(
            GumboxButton(
              label: 'Reschedule visit',
              variant: GumboxButtonVariant.secondary,
              onPressed: () {
                Navigator.of(ctx).pop();
                final svc = store.services
                    .where((s) => s.id == booking.serviceId)
                    .firstOrNull ?? store.services.first;
                showBookingFormSheet(
                  context,
                  store: store,
                  service: svc,
                  existing: booking,
                );
              },
            ),
          );
          actions.add(
            GumboxButton(
              label: 'Cancel booking',
              variant: GumboxButtonVariant.danger,
              onPressed: () {
                Navigator.of(ctx).pop();
                showCancelBookingSheet(context, store: store, booking: booking);
              },
            ),
          );
        }
        if (booking.needsPayment) {
          actions.add(
            GumboxButton(
              label: 'Pay now',
              onPressed: () {
                Navigator.of(ctx).pop();
                showBookingCheckoutSheet(context, store: store, booking: booking);
              },
            ),
          );
        }
        if (booking.extra?.status == 'PENDING' ||
            booking.extra?.status == 'APPROVED') {
          actions.add(
            GumboxButton(
              label: booking.extra?.status == 'APPROVED'
                  ? 'Pay extra ${GumboxCopy.formatRupee(booking.extra!.amountInr)}'
                  : 'Review extra charge',
              onPressed: () {
                Navigator.of(ctx).pop();
                showExtraChargeReviewSheet(
                  context,
                  store: store,
                  booking: booking,
                );
              },
            ),
          );
        }
        if (booking.status == 'COMPLETED' && booking.rating == null) {
          actions.add(
            GumboxButton(
              label: 'Rate service',
              variant: GumboxButtonVariant.secondary,
              onPressed: () {
                Navigator.of(ctx).pop();
                showRateServiceSheet(context, store: store, booking: booking);
              },
            ),
          );
        }
      } else {
        if (booking.status == 'CONFIRMED') {
          actions.add(
            GumboxButton(
              label: 'On the way',
              variant: GumboxButtonVariant.secondary,
              onPressed: () {
                Navigator.of(ctx).pop();
                showTransitionNoteSheet(
                  context,
                  store: store,
                  booking: booking,
                  targetStatus: 'EN_ROUTE',
                  title: 'Mark on the way',
                );
              },
            ),
          );
          actions.add(
            GumboxButton(
              label: 'Start visit',
              onPressed: () async {
                Navigator.of(ctx).pop();
                await store.transitionJob(booking, 'IN_PROGRESS');
              },
            ),
          );
        } else if (booking.status == 'EN_ROUTE') {
          actions.add(
            GumboxButton(
              label: 'Start visit',
              onPressed: () async {
                Navigator.of(ctx).pop();
                await store.transitionJob(booking, 'IN_PROGRESS');
              },
            ),
          );
        } else if (booking.status == 'IN_PROGRESS') {
          if (booking.extra == null && booking.paid && !booking.refunded) {
            actions.add(
              GumboxButton(
                label: 'Request extra charge',
                variant: GumboxButtonVariant.secondary,
                onPressed: () {
                  Navigator.of(ctx).pop();
                  showRequestExtraSheet(context, store: store, booking: booking);
                },
              ),
            );
          }
          if (booking.extra?.status != 'PENDING') {
            actions.add(
              GumboxButton(
                label: 'Complete service',
                onPressed: () {
                  Navigator.of(ctx).pop();
                  showTransitionNoteSheet(
                    context,
                    store: store,
                    booking: booking,
                    targetStatus: 'COMPLETED',
                    title: 'Complete service',
                  );
                },
              ),
            );
          }
        }
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${booking.bookingCode} · ${booking.tier == 'PREMIUM' ? 'Premium' : 'Regular'}',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
              ),
              GumboxPill(
                GumboxCopy.statusNames[booking.status] ?? booking.status,
                tone: GumboxPill.toneForStatus(booking.status),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GumboxStatusStepper(status: booking.status),
          const SizedBox(height: 10),
          GumboxKeyValueList(rows: kvRows),
          if (!isVendor &&
              booking.vendorId != null &&
              booking.vendorName != null) ...[
            const SizedBox(height: 8),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => showVendorPublicProfileSheet(
                context,
                store: store,
                vendorId: booking.vendorId!,
                fallbackName: booking.vendorName,
              ),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: GumboxColors.soft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: GumboxColors.line),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 18,
                      color: GumboxColors.leaf,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        booking.vendorAvgRating != null
                            ? '${booking.vendorName} · ${booking.vendorAvgRating!.toStringAsFixed(1)} (${booking.vendorReviewCount} ${booking.vendorReviewCount == 1 ? 'review' : 'reviews'})'
                            : '${booking.vendorName} · New vendor',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: GumboxColors.ink,
                        ),
                      ),
                    ),
                    const Text(
                      'View profile',
                      style: TextStyle(
                        color: GumboxColors.leaf,
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (booking.extra != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: booking.extra!.status == 'PENDING'
                    ? GumboxColors.pillWarmBg
                    : GumboxColors.soft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: booking.extra!.status == 'PENDING'
                      ? GumboxColors.accentWarmBorder
                      : GumboxColors.line,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Extra charge',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                          color: GumboxColors.ink,
                        ),
                      ),
                      GumboxPill(
                        switch (booking.extra!.status) {
                          'PENDING' => 'Pending approval',
                          'APPROVED' => 'Approved · unpaid',
                          'PAID' => 'Paid',
                          'DECLINED' => 'Declined',
                          _ => booking.extra!.status,
                        },
                        tone: booking.extra!.status == 'PENDING'
                            ? GumboxPillTone.warm
                            : (booking.extra!.status == 'DECLINED'
                                ? GumboxPillTone.red
                                : GumboxPillTone.normal),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  GumboxKeyValueList(
                    rows: [
                      ('Amount', GumboxCopy.formatRupee(booking.extra!.amountInr)),
                      ('Reason', GumboxCopy.formatExtraReason(booking.extra!.reasonCode)),
                      if (booking.extra!.notes.isNotEmpty)
                        ('Vendor notes', booking.extra!.notes),
                    ],
                  ),
                ],
              ),
            ),
          ],
          if (booking.rating != null) ...[
            const SizedBox(height: 8),
            Text(
              'Rating: ${booking.rating}/5',
              style: const TextStyle(color: GumboxColors.muted, fontSize: 14),
            ),
          ],
          if (booking.status == 'COMPLETED' && booking.tier == 'PREMIUM') ...[
            const SizedBox(height: 12),
            const Text(
              'Service summary',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 4),
            Text(
              '${booking.serviceName} was completed by ${booking.vendorName ?? 'the assigned vendor'}. ${booking.serviceDescription}',
              style: const TextStyle(color: GumboxColors.muted, height: 1.45),
            ),
          ],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 14),
            if (actions.length == 1)
              SizedBox(width: double.infinity, child: actions.first)
            else if (actions.length == 2)
              Row(
                children: [
                  Expanded(child: actions[0]),
                  const SizedBox(width: 8),
                  Expanded(child: actions[1]),
                ],
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: actions[0]),
                      const SizedBox(width: 8),
                      Expanded(child: actions[1]),
                    ],
                  ),
                  for (var i = 2; i < actions.length; i++) ...[
                    const SizedBox(height: 8),
                    SizedBox(width: double.infinity, child: actions[i]),
                  ],
                ],
              ),
          ],
          if (booking.paymentReference != null &&
              booking.paymentReference!.isNotEmpty) ...[
            const SizedBox(height: 8),
            GumboxButton(
              label: 'Refresh payment status',
              variant: GumboxButtonVariant.secondary,
              compact: true,
              fullWidth: true,
              onPressed: () => store.refreshPaymentStatus(
                booking.paymentReference!,
                booking,
              ),
            ),
          ],
          if (booking.transactions.isNotEmpty) ...[
            const SizedBox(height: 10),
            GumboxAccordion(
              title: 'Payment activity',
              child: GumboxTimeline(
                entries: booking.transactions
                    .map((t) =>
                        '${t.kind} · ${t.id} · ${GumboxCopy.formatRupee(t.amountInr)} · ${t.status} · ${t.gateway}${t.method.isNotEmpty ? ' · ${t.method}' : ''}')
                    .toList(),
              ),
            ),
          ],
          const SizedBox(height: 6),
          GumboxAccordion(
            title: 'Activity history',
            child: GumboxTimeline(entries: booking.history),
          ),
        ],
      );
    },
    ),
  );
}

void showCancelBookingSheet(
  BuildContext context, {
  required GumboxStore store,
  required BookingRecord booking,
}) {
  final reason = TextEditingController(text: 'Schedule changed');
  showGumboxSheet<void>(
    context,
    title: 'Cancel booking',
    builder: (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (booking.paid && !booking.refunded) ...[
          Container(
            padding: const EdgeInsets.all(11),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: GumboxColors.pillWarmBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'You paid ${GumboxCopy.formatRupee(booking.totalInr)}. Cancelling will release your slot and submit a refund request for finance review.',
              style: const TextStyle(
                color: GumboxColors.pillWarmInk,
                fontSize: 13.5,
                height: 1.4,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
        GumboxField(
          label: 'Cancellation reason',
          child: TextField(controller: reason, maxLength: 140),
        ),
        const SizedBox(height: 12),
        GumboxButton(
          label: 'Confirm cancellation',
          variant: GumboxButtonVariant.danger,
          fullWidth: true,
          onPressed: () async {
            final text = reason.text.trim();
            if (text.length < 5) {
              store.showNotice('Enter a brief cancellation reason (min 5 chars).');
              return;
            }
            Navigator.of(ctx).pop();
            await store.cancelBooking(booking, text);
          },
        ),
      ],
    ),
  );
}

void showTransitionNoteSheet(
  BuildContext context, {
  required GumboxStore store,
  required BookingRecord booking,
  required String targetStatus,
  required String title,
}) {
  final noteCtrl = TextEditingController();
  showGumboxSheet<void>(
    context,
    title: title,
    builder: (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GumboxField(
          label: 'Optional note (up to 500 chars)',
          child: TextField(
            controller: noteCtrl,
            maxLines: 3,
            maxLength: 500,
          ),
        ),
        const SizedBox(height: 12),
        GumboxButton(
          label: title,
          fullWidth: true,
          onPressed: () async {
            Navigator.of(ctx).pop();
            await store.transitionJob(
              booking,
              targetStatus,
              note: noteCtrl.text.trim(),
            );
          },
        ),
      ],
    ),
  );
}

void showBookingCheckoutSheet(
  BuildContext context, {
  required GumboxStore store,
  required BookingRecord booking,
}) {
  String gateway = 'Cashfree';
  String method = 'UPI';
  String mockOutcome = 'CAPTURE';

  showGumboxSheet<void>(
    context,
    title: 'Checkout',
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${booking.bookingCode} · Pay ${GumboxCopy.formatRupee(booking.amountInr)} to ${booking.isDirect ? '${booking.vendorName ?? 'your vendor'} directly (0% Gumbox commission)' : 'Gumbox'}.',
            style: const TextStyle(color: GumboxColors.muted, height: 1.45),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: GumboxField(
                  label: 'Payment gateway',
                  child: GumboxDropdown<String>(
                    value: gateway,
                    items: const [
                      DropdownMenuItem(value: 'Razorpay', child: Text('Razorpay')),
                      DropdownMenuItem(value: 'Cashfree', child: Text('Cashfree')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => gateway = v);
                    },
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GumboxField(
                  label: 'Payment method',
                  child: GumboxDropdown<String>(
                    value: method,
                    items: const [
                      DropdownMenuItem(value: 'UPI', child: Text('UPI')),
                      DropdownMenuItem(value: 'Card', child: Text('Card')),
                      DropdownMenuItem(value: 'Net banking', child: Text('Net banking')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => method = v);
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GumboxField(
            label: 'Staging payment result',
            child: GumboxDropdown<String>(
              value: mockOutcome,
              items: const [
                DropdownMenuItem(value: 'CAPTURE', child: Text('Success (capture)')),
                DropdownMenuItem(value: 'FAIL', child: Text('Simulate fail')),
                DropdownMenuItem(value: 'CANCEL', child: Text('Simulate cancel')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => mockOutcome = v);
              },
            ),
          ),
          const SizedBox(height: 16),
          GumboxButton(
            label: mockOutcome == 'CAPTURE' ? 'Pay now' : 'Run test payment',
            fullWidth: true,
            onPressed: () async {
              Navigator.of(ctx).pop();
              await store.processBookingPayment(
                booking: booking,
                gateway: gateway,
                method: method,
                mockOutcome: mockOutcome,
              );
            },
          ),
        ],
      ),
    ),
  );
}

void showRequestExtraSheet(
  BuildContext context, {
  required GumboxStore store,
  required BookingRecord booking,
}) {
  final amount = TextEditingController();
  final notesCtrl = TextEditingController();
  String reason = 'PART';
  showGumboxSheet<void>(
    context,
    title: 'Request an extra charge',
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GumboxField(
            label: 'Additional amount (₹)',
            child: TextField(
              controller: amount,
              keyboardType: TextInputType.number,
            ),
          ),
          const SizedBox(height: 12),
          GumboxField(
            label: 'Reason',
            child: GumboxDropdown<String>(
              value: reason,
              items: GumboxCopy.extraReasons
                  .map((r) => DropdownMenuItem(value: r.$1, child: Text(r.$2)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => reason = v);
              },
            ),
          ),
          const SizedBox(height: 12),
          GumboxField(
            label: 'Notes (optional)',
            child: TextField(
              controller: notesCtrl,
              maxLines: 2,
              maxLength: 220,
            ),
          ),
          const SizedBox(height: 12),
          GumboxButton(
            label: 'Send for customer approval',
            fullWidth: true,
            onPressed: () async {
              final value = int.tryParse(amount.text.trim()) ?? 0;
              if (value < 1) {
                store.showNotice('Enter a valid amount.');
                return;
              }
              Navigator.of(ctx).pop();
              await store.requestExtraCharge(
                booking: booking,
                amountInr: value,
                reasonCode: reason,
                notes: notesCtrl.text.trim(),
              );
            },
          ),
        ],
      ),
    ),
  );
}

void showExtraChargeReviewSheet(
  BuildContext context, {
  required GumboxStore store,
  required BookingRecord booking,
}) {
  final extra = booking.extra;
  if (extra == null) return;
  String gateway = booking.gateway ?? 'Razorpay';
  String method = booking.paymentMethod ?? 'UPI';
  String mockOutcome = 'CAPTURE';

  showGumboxSheet<void>(
    context,
    title: 'Review extra charge',
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: GumboxColors.pillWarmBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: GumboxColors.accentWarmBorder),
            ),
            child: GumboxKeyValueList(
              rows: [
                ('Amount', GumboxCopy.formatRupee(extra.amountInr)),
                ('Reason', GumboxCopy.formatExtraReason(extra.reasonCode)),
                if (extra.notes.isNotEmpty) ('Vendor notes', extra.notes),
                (
                  'Payable to',
                  booking.isDirect ? (booking.vendorName ?? 'Vendor') : 'Gumbox',
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: GumboxField(
                  label: 'Payment gateway',
                  child: GumboxDropdown<String>(
                    value: gateway,
                    items: const [
                      DropdownMenuItem(value: 'Razorpay', child: Text('Razorpay')),
                      DropdownMenuItem(value: 'Cashfree', child: Text('Cashfree')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => gateway = v);
                    },
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GumboxField(
                  label: 'Payment method',
                  child: GumboxDropdown<String>(
                    value: method,
                    items: const [
                      DropdownMenuItem(value: 'UPI', child: Text('UPI')),
                      DropdownMenuItem(value: 'Card', child: Text('Card')),
                      DropdownMenuItem(value: 'Net banking', child: Text('Net banking')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => method = v);
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GumboxField(
            label: 'Staging payment result',
            child: GumboxDropdown<String>(
              value: mockOutcome,
              items: const [
                DropdownMenuItem(value: 'CAPTURE', child: Text('Success (capture)')),
                DropdownMenuItem(value: 'FAIL', child: Text('Simulate fail')),
                DropdownMenuItem(value: 'CANCEL', child: Text('Simulate cancel')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => mockOutcome = v);
              },
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: GumboxButton(
                  label: 'Decline charge',
                  variant: GumboxButtonVariant.danger,
                  fullWidth: true,
                  onPressed: () async {
                    Navigator.of(ctx).pop();
                    await store.declineExtraCharge(booking);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GumboxButton(
                  label: mockOutcome == 'CAPTURE' ? 'Approve and pay' : 'Run test',
                  fullWidth: true,
                  onPressed: () async {
                    Navigator.of(ctx).pop();
                    await store.payExtraCharge(
                      booking: booking,
                      gateway: gateway,
                      method: method,
                      mockOutcome: mockOutcome,
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

Future<void> showPendingReviewDialog(
  BuildContext context, {
  required GumboxStore store,
  required BookingRecord booking,
  required VoidCallback onReviewLater,
  required VoidCallback onRateNow,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      backgroundColor: GumboxColors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
      title: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: GumboxColors.soft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.star_rounded,
              color: GumboxColors.leaf,
              size: 28,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'How was your service?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: GumboxColors.ink,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
      content: Text(
        '${booking.serviceName} (${booking.bookingCode})'
        '${booking.vendorName != null ? ' by ${booking.vendorName}' : ''} '
        'is completed. Please take a moment to rate your experience.',
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 13.5,
          color: GumboxColors.muted,
          height: 1.45,
        ),
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: GumboxButton(
                label: 'Review later',
                variant: GumboxButtonVariant.secondary,
                fullWidth: true,
                onPressed: () {
                  onReviewLater();
                  Navigator.of(ctx).pop();
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GumboxButton(
                label: 'Rate now',
                fullWidth: true,
                onPressed: () {
                  onRateNow();
                  Navigator.of(ctx).pop();
                  showRateServiceSheet(
                    context,
                    store: store,
                    booking: booking,
                  );
                },
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

void showRateServiceSheet(
  BuildContext context, {
  required GumboxStore store,
  required BookingRecord booking,
}) {
  int rating = 5;
  final commentCtrl = TextEditingController();
  const labels = {
    1: 'Very poor',
    2: 'Poor',
    3: 'Okay',
    4: 'Good',
    5: 'Excellent',
  };
  showGumboxSheet<void>(
    context,
    title: 'Rate your service',
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${booking.serviceName} · ${booking.bookingCode}'
            '${booking.vendorName != null ? ' · ${booking.vendorName}' : ''}',
            style: const TextStyle(
              fontSize: 13.5,
              color: GumboxColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (index) {
              final star = index + 1;
              final filled = star <= rating;
              return IconButton(
                onPressed: () => setState(() => rating = star),
                iconSize: 38,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                icon: Icon(
                  filled ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: filled ? GumboxColors.leaf : GumboxColors.line,
                ),
              );
            }),
          ),
          Text(
            '$rating / 5 · ${labels[rating] ?? ''}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: GumboxColors.leaf,
            ),
          ),
          const SizedBox(height: 14),
          GumboxField(
            label: 'Comment (optional)',
            child: TextField(
              controller: commentCtrl,
              maxLines: 3,
              maxLength: 500,
              decoration: const InputDecoration(
                hintText: 'Share a quick note about the visit…',
              ),
            ),
          ),
          const SizedBox(height: 12),
          GumboxButton(
            label: 'Submit rating',
            fullWidth: true,
            onPressed: () async {
              Navigator.of(ctx).pop();
              await store.rateBooking(
                booking,
                rating,
                comment: commentCtrl.text.trim(),
              );
            },
          ),
        ],
      ),
    ),
  );
}
