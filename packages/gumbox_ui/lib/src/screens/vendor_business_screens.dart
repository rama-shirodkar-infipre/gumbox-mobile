part of 'vendor_screens.dart';

class VendorSubscriptionsScreen extends StatelessWidget {
  const VendorSubscriptionsScreen({super.key, required this.store});

  final GumboxStore store;

  @override
  Widget build(BuildContext context) {
    final vendor = store.activeVendor;
    if (vendor == null) {
      return const GumboxEmpty('Register a business to view subscriptions.');
    }
    final active = vendor.hasActiveSubscription;
    final pricing = store.vendorPricingForType(vendor.vendorType);
    final records = store.subscriptions
        .where((r) => r.vendorId == vendor.id)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VendorSubPageBackBar(onBack: () => store.openVendorSubPage(null)),
        const GumboxPageTitle(
          eyebrow: 'Vendor app',
          title: 'Subscriptions',
          subtitle:
              'Choose your service tier and pay Gumbox for the subscription duration you need.',
        ),
        GumboxPanel(
          dark: true,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                active
                    ? '${vendor.displayTier} subscription active'
                    : 'Activate your subscription',
                style: const TextStyle(
                  color: GumboxColors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                active
                    ? 'Current period ends ${GumboxCopy.formatDate(vendor.subscriptionEnd!)}.'
                    : (vendor.isApproved
                        ? 'Choose a plan to be eligible for new offers.'
                        : 'Subscription checkout opens after the vendor application is approved.'),
                style: const TextStyle(
                  color: GumboxColors.darkMuted,
                  height: 1.45,
                ),
              ),
              if (vendor.isApproved) ...[
                const SizedBox(height: 14),
                GumboxButton(
                  label: 'Choose plan & pay',
                  variant: GumboxButtonVariant.light,
                  onPressed: () => _showSubscriptionCheckout(context, vendor),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        GumboxPanel(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${vendor.displayType} pricing',
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              GumboxDataTable(
                headers: const ['Plan', 'Monthly', 'Quarterly', 'Annual'],
                rows: [
                  for (final entry in pricing.entries)
                    [
                      Text(
                        '${vendor.displayType} ${entry.key}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      for (final price in entry.value)
                        Text(GumboxCopy.formatRupee(price)),
                    ],
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Premium plans receive priority among eligible matching vendors.',
                style: TextStyle(color: GumboxColors.muted, fontSize: 13.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GumboxPanel(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Payment history',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              if (records.isEmpty)
                const GumboxEmpty('No subscription payments recorded.')
              else
                GumboxDataTable(
                  headers: const ['Payment', 'Plan', 'Period ends', 'Amount', 'Status'],
                  rows: [
                    for (final r in records)
                      [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r.id, style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text(
                              r.gateway,
                              style: const TextStyle(fontSize: 12, color: GumboxColors.muted),
                            ),
                          ],
                        ),
                        Text('${r.tier} · ${r.termMonths} mo'),
                        Text(r.status == 'Paid' ? GumboxCopy.formatDate(r.endAt) : '—'),
                        Text(GumboxCopy.formatRupee(r.amountInr)),
                        GumboxPill(r.status),
                      ],
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  void _showSubscriptionCheckout(BuildContext context, VendorProfile vendor) {
    String tier = vendor.tier;
    int termMonths = 1;
    String gateway = 'Razorpay';
    String method = 'UPI';
    bool acknowledgeTierChange = false;
    String mockOutcome = 'CAPTURE';

    showGumboxSheet<void>(
      context,
      title: 'Vendor subscription checkout',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final pricing = store.vendorPricingForType(vendor.vendorType);
          final prices =
              pricing[tier == 'PREMIUM' ? 'Premium' : 'Regular'] ?? const [];
          final idx = switch (termMonths) { 1 => 0, 3 => 1, _ => 2 };
          final amount = idx < prices.length ? prices[idx] : null;
          final base = vendor.hasActiveSubscription && vendor.tier == tier
              ? vendor.subscriptionEnd!
              : DateTime.now();
          final end = DateTime(base.year, base.month + termMonths, base.day);
          final switchingTier = vendor.hasActiveSubscription && tier != vendor.tier;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Gumbox · ${vendor.displayType}. Renewing the same tier extends the current term. A tier change starts a new term immediately.',
                style: const TextStyle(color: GumboxColors.muted, height: 1.45),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: GumboxField(
                      label: 'Subscription tier',
                      child: GumboxDropdown<String>(
                        value: tier,
                        items: const [
                          DropdownMenuItem(value: 'REGULAR', child: Text('Regular')),
                          DropdownMenuItem(value: 'PREMIUM', child: Text('Premium')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => tier = v);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GumboxField(
                      label: 'Billing duration',
                      child: GumboxDropdown<int>(
                        value: termMonths,
                        items: GumboxCopy.vendorTerms
                            .map((t) => DropdownMenuItem(
                                  value: t.$1,
                                  child: Text('${t.$2} · ${t.$1} mo'),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => termMonths = v);
                        },
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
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
              if (switchingTier) ...[
                const SizedBox(height: 10),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: acknowledgeTierChange,
                  onChanged: (v) =>
                      setState(() => acknowledgeTierChange = v ?? false),
                  title: const Text(
                    'I understand changing tier starts a new term immediately.',
                    style: TextStyle(fontSize: 13.5),
                  ),
                ),
              ],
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
              const SizedBox(height: 14),
              Text(
                amount == null
                    ? 'Plan unavailable'
                    : '${GumboxCopy.formatRupee(amount)} · Through ${GumboxCopy.formatDate(end)}',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 14),
              GumboxButton(
                label: mockOutcome == 'CAPTURE' ? 'Pay now' : 'Run test payment',
                fullWidth: true,
                onPressed: (amount == null ||
                        (switchingTier && !acknowledgeTierChange))
                    ? null
                    : () async {
                        Navigator.of(ctx).pop();
                        await store.buyVendorSubscription(
                          tier: tier,
                          termMonths: termMonths,
                          gateway: gateway,
                          method: method,
                          acknowledgeImmediateTierChange: switchingTier,
                          mockOutcome: mockOutcome,
                        );
                      },
              ),
            ],
          );
        },
      ),
    );
  }
}

class VendorApplicationScreen extends StatelessWidget {
  const VendorApplicationScreen({super.key, required this.store});

  final GumboxStore store;

  @override
  Widget build(BuildContext context) {
    final vendor = store.activeVendor;
    if (vendor == null) {
      return const GumboxEmpty('No vendor application submitted yet.');
    }
    final rejected = vendor.reviewStatus == 'CHANGES_REQUESTED';
    final approved = vendor.reviewStatus == 'APPROVED';
    final title = rejected
        ? 'Changes requested'
        : (approved ? 'Application approved' : 'Application under review');
    final desc = rejected
        ? (vendor.reviewReason.isNotEmpty
            ? vendor.reviewReason
            : 'Review the business and verification details before resubmitting.')
        : (approved
            ? 'Your application is approved. Activate your subscription and go online to start receiving offers.'
            : 'Operations will review your services, coverage and verification documents.');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VendorSubPageBackBar(onBack: () => store.openVendorSubPage(null)),
        GumboxPageTitle(
          eyebrow: 'Vendor registration',
          title: title,
          subtitle: vendor.name,
        ),
        GumboxPanel(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Application status',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                desc,
                style: const TextStyle(color: GumboxColors.muted, height: 1.5),
              ),
              const SizedBox(height: 14),
              GumboxTimeline(entries: vendor.history),
              if (vendor.documents.isNotEmpty) ...[
                const SizedBox(height: 14),
                const Text(
                  'Uploaded documents',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                for (final doc in vendor.documents.values)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: GumboxColors.line)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                GumboxCopy.documentTypes[doc.kind] ?? doc.kind,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                              Text(
                                '${doc.fileName} · ${doc.scanStatus}',
                                style: const TextStyle(
                                  color: GumboxColors.muted,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        GumboxButton(
                          label: 'Preview',
                          variant: GumboxButtonVariant.secondary,
                          compact: true,
                          onPressed: () async {
                            final bytes =
                                await store.previewVendorDocument(doc);
                            if (bytes == null || !context.mounted) return;
                            final isImage = RegExp(
                              r'\.(png|jpe?g)$',
                              caseSensitive: false,
                            ).hasMatch(doc.fileName);
                            showGumboxSheet<void>(
                              context,
                              title: GumboxCopy.documentTypes[doc.kind] ??
                                  doc.kind,
                              builder: (_) => Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    '${doc.fileName} · ${(bytes.length / 1024).toStringAsFixed(1)} KB · ${doc.scanStatus}',
                                    style: const TextStyle(
                                      color: GumboxColors.muted,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  if (isImage)
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Image.memory(
                                        Uint8List.fromList(bytes),
                                        fit: BoxFit.contain,
                                      ),
                                    )
                                  else
                                    const GumboxEmpty(
                                      'PDF downloaded securely. Use a device PDF viewer to inspect pages.',
                                      icon: 'jobs',
                                      title: 'PDF Ready',
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
              ],
              if (rejected || approved) ...[
                const SizedBox(height: 16),
                GumboxButton(
                  label: rejected ? 'Correct and resubmit' : 'View subscriptions',
                  onPressed: () {
                    if (rejected) {
                      store.openVendorRegister(resubmit: true);
                    } else {
                      store.openVendorSubPage('subscriptions');
                    }
                  },
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

