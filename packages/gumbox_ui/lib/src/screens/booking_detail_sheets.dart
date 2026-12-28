part of 'booking_sheets.dart';

void showBookingDetailSheet(
  BuildContext context, {
  required GumboxStore store,
  required BookingRecord booking,
}) {
  if (store.isLiveApi) {
    store.refreshBookingDetail(booking);
  }
  showGumboxSheet<void>(
    context,
    title: booking.serviceName,
    builder: (ctx) => ListenableBuilder(
      listenable: store,
      builder: (ctx, _) {
      final isVendor = store.isVendor;
      final addressDetails = [
        '${GumboxCopy.formatPropertyType(booking.propertyType)} Â· ${booking.addressLine}',
        if (booking.landmark.isNotEmpty) booking.landmark,
        if (booking.accessNotes.isNotEmpty) booking.accessNotes,
        if (booking.instructions.isNotEmpty) booking.instructions,
      ].join('\n');

      final kvRows = <(String, String)>[
        (
          'Visit',
          '${GumboxCopy.formatDateTimeIst(booking.slotStart)} Â· ${booking.areaLabel}',
        ),
        ('Vendor', booking.vendorName ?? 'Unassigned'),
        if (isVendor) ('Customer', booking.customerName),
        if (booking.addressLine.isNotEmpty) ('Service address', addressDetails),
        if (booking.contactMobile.isNotEmpty)
          ('Contact mobile', booking.contactMobile),
        (
          booking.refunded
              ? 'Payment refunded'
              : (booking.paid ? booking.paidLabel : 'Amount due'),
          '${GumboxCopy.formatRupee(booking.totalInr)}'
              '${booking.gateway != null ? ' Â· ${booking.gateway}' : ''}'
              '${booking.paymentReference != null ? ' Â· ${booking.paymentReference}' : ''}',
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
        if (booking.extra?.status == 'PENDING') {
          actions.add(
            GumboxButton(
              label: 'Review extra charge',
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
              onPressed: () async {
                Navigator.of(ctx).pop();
                await store.transitionJob(booking, 'EN_ROUTE');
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
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  await store.transitionJob(booking, 'COMPLETED');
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
                '${booking.bookingCode} Â· ${booking.tier == 'PREMIUM' ? 'Premium' : 'Regular'}',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
              ),
              GumboxPill(
                GumboxCopy.statusNames[booking.status] ?? booking.status,
                tone: GumboxPill.toneForStatus(booking.status),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GumboxKeyValueList(rows: kvRows),
          if (booking.extra != null) ...[
            const SizedBox(height: 10),
            Text(
              'Extra charge: ${GumboxCopy.formatRupee(booking.extra!.amountInr)} Â· ${booking.extra!.status}',
              style: const TextStyle(color: GumboxColors.muted, fontSize: 14),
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
            Wrap(spacing: 8, runSpacing: 8, children: actions),
          ],
          if (store.isLiveApi &&
              booking.paymentReference != null &&
              booking.paymentReference!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: GumboxButton(
                label: 'Refresh payment status',
                variant: GumboxButtonVariant.secondary,
                compact: true,
                onPressed: () => store.refreshPaymentStatus(
                  booking.paymentReference!,
                  booking,
                ),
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
                        '${t.kind} Â· ${t.id} Â· ${GumboxCopy.formatRupee(t.amountInr)} Â· ${t.status} Â· ${t.gateway}${t.method.isNotEmpty ? ' Â· ${t.method}' : ''}')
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
        GumboxField(
          label: 'Cancellation reason',
          child: TextField(controller: reason),
        ),
        const SizedBox(height: 16),
        GumboxButton(
          label: 'Confirm cancellation',
          onPressed: () async {
            final text = reason.text.trim();
            if (text.isEmpty) return;
            Navigator.of(ctx).pop();
            await store.cancelBooking(booking, text);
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
  String result = 'Success';

  showGumboxSheet<void>(
    context,
    title: 'Demo checkout',
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${booking.bookingCode} Â· Pay ${GumboxCopy.formatRupee(booking.amountInr)} to ${booking.isDirect ? '${booking.vendorName ?? 'your vendor'} directly (0% Gumbox commission)' : 'Gumbox'}.',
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
          if (!store.isLiveApi) ...[
            const SizedBox(height: 12),
            GumboxField(
              label: 'Simulated result',
              child: GumboxDropdown<String>(
                value: result,
                items: const [
                  DropdownMenuItem(value: 'Success', child: Text('Success')),
                  DropdownMenuItem(value: 'Failed', child: Text('Failed')),
                  DropdownMenuItem(value: 'Cancelled', child: Text('Cancelled')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => result = v);
                },
              ),
            ),
          ],
          const SizedBox(height: 16),
          GumboxButton(
            label: store.isLiveApi ? 'Pay now' : 'Simulate payment',
            onPressed: () async {
              Navigator.of(ctx).pop();
              await store.processBookingPayment(
                booking: booking,
                gateway: gateway,
                method: method,
                simulatedResult: result,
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
  String reason = 'PART';
  showGumboxSheet<void>(
    context,
    title: 'Request an extra charge',
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GumboxField(
            label: 'Additional amount (â‚¹)',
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
          const SizedBox(height: 16),
          GumboxButton(
            label: 'Send for customer approval',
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
  String result = 'Success';

  showGumboxSheet<void>(
    context,
    title: 'Review extra charge',
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${GumboxCopy.formatExtraReason(extra.reasonCode)} Â· ${GumboxCopy.formatRupee(extra.amountInr)} payable to ${booking.isDirect ? (booking.vendorName ?? 'Vendor') : 'Gumbox'}.',
            style: const TextStyle(color: GumboxColors.ink, height: 1.45),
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
          if (!store.isLiveApi) ...[
            const SizedBox(height: 12),
            GumboxField(
              label: 'Simulated result',
              child: GumboxDropdown<String>(
                value: result,
                items: const [
                  DropdownMenuItem(value: 'Success', child: Text('Success')),
                  DropdownMenuItem(value: 'Failed', child: Text('Failed')),
                  DropdownMenuItem(value: 'Cancelled', child: Text('Cancelled')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => result = v);
                },
              ),
            ),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              GumboxButton(
                label: 'Approve and simulate payment',
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  await store.payExtraCharge(
                    booking: booking,
                    gateway: gateway,
                    method: method,
                    simulatedResult: result,
                  );
                },
              ),
              GumboxButton(
                label: 'Decline charge',
                variant: GumboxButtonVariant.danger,
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  await store.declineExtraCharge(booking);
                },
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

void showRateServiceSheet(
  BuildContext context, {
  required GumboxStore store,
  required BookingRecord booking,
}) {
  int rating = 5;
  showGumboxSheet<void>(
    context,
    title: 'Rate your service',
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GumboxField(
            label: 'Rating',
            child: GumboxDropdown<int>(
              value: rating,
              items: const [
                DropdownMenuItem(value: 5, child: Text('5 Â· Excellent')),
                DropdownMenuItem(value: 4, child: Text('4 Â· Good')),
                DropdownMenuItem(value: 3, child: Text('3 Â· Okay')),
                DropdownMenuItem(value: 2, child: Text('2 Â· Poor')),
                DropdownMenuItem(value: 1, child: Text('1 Â· Very poor')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => rating = v);
              },
            ),
          ),
          const SizedBox(height: 16),
          GumboxButton(
            label: 'Submit rating',
            onPressed: () async {
              Navigator.of(ctx).pop();
              await store.rateBooking(booking, rating);
            },
          ),
        ],
      ),
    ),
  );
}
