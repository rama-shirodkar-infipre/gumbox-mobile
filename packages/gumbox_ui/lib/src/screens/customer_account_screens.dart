part of 'customer_screens.dart';

class CustomerPlansScreen extends StatelessWidget {
  const CustomerPlansScreen({super.key, required this.store});

  final GumboxStore store;

  @override
  Widget build(BuildContext context) {
    final customer = store.currentCustomer;
    final hasPlus = customer?.hasPlus ?? false;
    final records = store.subscriptions
        .where((r) => r.customerId == customer?.id)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const GumboxPageTitle(
          eyebrow: 'Membership',
          title: 'Choose how you book',
          subtitle:
              'Create a customer account for free. Choose a service tier on each booking.',
        ),
        GumboxPanel(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GumboxPill(hasPlus ? 'Available' : 'Current plan'),
              const SizedBox(height: 10),
              const Text(
                'Gumbox Free',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                '₹0 to join. Book Regular or Premium services and track payments and visits.',
                style: TextStyle(color: GumboxColors.muted, height: 1.5),
              ),
              if (hasPlus) ...[
                const SizedBox(height: 6),
                const Text(
                  'Your account returns to Free when Plus expires. Renewal is manual.',
                  style: TextStyle(color: GumboxColors.muted, height: 1.45),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        GumboxPanel(
          dark: true,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GumboxPill(
                hasPlus ? 'Current plan' : 'Optional membership',
                tone: GumboxPillTone.light,
              ),
              const SizedBox(height: 10),
              const Text(
                'Gumbox Plus',
                style: TextStyle(
                  color: GumboxColors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${GumboxCopy.formatRupee(store.customerPlusPrices[1] ?? 149)}/month · ${GumboxCopy.formatRupee(store.customerPlusPrices[12] ?? 799)}/year · ₹50 off Premium bookings.',
                style: const TextStyle(
                  color: GumboxColors.darkMuted,
                  height: 1.5,
                ),
              ),
              if (hasPlus && customer?.membershipEnd != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Active through ${GumboxCopy.formatDate(customer!.membershipEnd!)}',
                  style: const TextStyle(color: GumboxColors.white),
                ),
              ],
              const SizedBox(height: 14),
              GumboxButton(
                label: hasPlus ? 'Renew Plus' : 'Choose term & pay',
                variant: GumboxButtonVariant.light,
                onPressed: () => _showPlusCheckout(context, store),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GumboxPanel(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Membership payments',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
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
                              '${r.gateway}${r.method.isNotEmpty ? ' · ${r.method}' : ''}',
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

  void _showPlusCheckout(BuildContext context, GumboxStore store) {
    int termMonths = 1;
    String gateway = 'Razorpay';
    String method = 'UPI';
    String mockOutcome = 'CAPTURE';

    showGumboxSheet<void>(
      context,
      title: 'Gumbox Plus checkout',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final customer = store.currentCustomer;
          final base = customer?.hasPlus == true
              ? customer!.membershipEnd!
              : DateTime.now();
          final end = DateTime(base.year, base.month + termMonths, base.day);
          final price = store.customerPlusPrices[termMonths];

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Pay Gumbox for the selected term. An early renewal extends your current membership.',
                style: TextStyle(color: GumboxColors.muted, height: 1.45),
              ),
              const SizedBox(height: 12),
              GumboxField(
                label: 'Billing duration',
                child: GumboxDropdown<int>(
                  value: termMonths,
                  items: GumboxCopy.customerTerms
                      .map((t) => DropdownMenuItem(value: t.$1, child: Text(t.$2)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => termMonths = v);
                  },
                ),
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
                price == null
                    ? 'Plan unavailable'
                    : '${GumboxCopy.formatRupee(price)} · Through ${GumboxCopy.formatDate(end)}',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 14),
              GumboxButton(
                label: mockOutcome == 'CAPTURE' ? 'Pay now' : 'Run test payment',
                onPressed: price == null
                    ? null
                    : () async {
                        Navigator.of(ctx).pop();
                        await store.buyCustomerPlus(
                          termMonths: termMonths,
                          gateway: gateway,
                          method: method,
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

class CustomerAccountScreen extends StatelessWidget {
  const CustomerAccountScreen({super.key, required this.store});

  final GumboxStore store;

  @override
  Widget build(BuildContext context) {
    final customer = store.currentCustomer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GumboxPageTitle(
          eyebrow: 'Customer app',
          title: 'My account',
          subtitle: customer?.name ?? '',
        ),
        GumboxPanel(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              _AccountLinkRow(
                icon: 'star',
                label: 'Membership',
                onTap: () => store.setTab(2),
              ),
              const Divider(height: 1),
              _AccountLinkRow(
                icon: 'jobs',
                label: 'Bookings',
                onTap: () => store.setTab(1),
              ),
              const Divider(height: 1),
              _AccountLinkRow(
                icon: 'pin',
                label: 'Saved addresses (${store.addresses.length})',
                onTap: () => _showAddressesSheet(context, store),
              ),
              const Divider(height: 1),
              _AccountLinkRow(
                icon: 'people',
                label: 'Edit profile',
                onTap: () => _showEditProfileSheet(context, store),
              ),
              const Divider(height: 1),
              _AccountLinkRow(
                icon: 'check',
                label: 'Change password',
                onTap: () => _showChangePasswordSheet(context, store),
              ),
              const SizedBox(height: 14),
              GumboxButton(
                label: 'Sign out',
                variant: GumboxButtonVariant.secondary,
                fullWidth: true,
                onPressed: () => showSignOutDialog(context, store.signOut),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showAddressesSheet(BuildContext context, GumboxStore store) {
    showGumboxSheet<void>(
      context,
      title: 'Saved addresses',
      builder: (ctx) => ListenableBuilder(
        listenable: store,
        builder: (ctx, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (store.addresses.isEmpty)
              const GumboxEmpty('No saved addresses yet.')
            else
              for (final a in store.addresses)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: GumboxColors.line)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${a.label} · ${GumboxCopy.formatPropertyType(a.propertyType)}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${a.addressLine}\n${store.areaLabelById(a.areaId)} · ${a.contactMobile}',
                        style: const TextStyle(
                          color: GumboxColors.muted,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          GumboxButton(
                            label: 'Edit',
                            variant: GumboxButtonVariant.secondary,
                            compact: true,
                            onPressed: () {
                              Navigator.of(ctx).pop();
                              _showAddressFormSheet(context, store, existing: a);
                            },
                          ),
                          GumboxButton(
                            label: 'Remove',
                            variant: GumboxButtonVariant.danger,
                            compact: true,
                            onPressed: () => store.updateCustomerAddress(
                              CustomerAddress(
                                id: a.id,
                                label: a.label,
                                areaId: a.areaId,
                                addressLine: a.addressLine,
                                propertyType: a.propertyType,
                                landmark: a.landmark,
                                contactName: a.contactName,
                                contactMobile: a.contactMobile,
                                accessNotes: a.accessNotes,
                                active: false,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            const SizedBox(height: 14),
            GumboxButton(
              label: 'Add new address',
              onPressed: () {
                Navigator.of(ctx).pop();
                _showAddressFormSheet(context, store);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showAddressFormSheet(
    BuildContext context,
    GumboxStore store, {
    CustomerAddress? existing,
  }) {
    final labelCtrl = TextEditingController(text: existing?.label ?? 'Home');
    final lineCtrl = TextEditingController(text: existing?.addressLine ?? '');
    final mobileCtrl = TextEditingController(
      text: existing?.contactMobile ?? store.currentCustomer?.mobile ?? '9000000000',
    );
    final landmarkCtrl = TextEditingController(text: existing?.landmark ?? '');
    String propertyType = existing?.propertyType ?? 'HOME';
    final cityAreas = store.areasForCity(store.selectedCityName);
    int areaId = existing?.areaId ?? (cityAreas.isNotEmpty ? cityAreas.first.id : 1);

    showGumboxSheet<void>(
      context,
      title: existing != null ? 'Edit address' : 'Add address',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GumboxField(label: 'Label', child: TextField(controller: labelCtrl)),
            const SizedBox(height: 10),
            GumboxField(
              label: 'Service area',
              child: GumboxDropdown<int>(
                value: areaId,
                items: cityAreas
                    .map((a) => DropdownMenuItem(value: a.id, child: Text(a.label)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => areaId = v);
                },
              ),
            ),
            const SizedBox(height: 10),
            GumboxField(
              label: 'Address line',
              child: TextField(controller: lineCtrl),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: GumboxField(
                    label: 'Property type',
                    child: GumboxDropdown<String>(
                      value: propertyType,
                      items: GumboxCopy.propertyTypes
                          .map((t) => DropdownMenuItem(
                                value: t,
                                child: Text(GumboxCopy.formatPropertyType(t)),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => propertyType = v);
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GumboxField(
                    label: 'Mobile',
                    child: TextField(controller: mobileCtrl),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            GumboxField(
              label: 'Landmark (optional)',
              child: TextField(controller: landmarkCtrl),
            ),
            const SizedBox(height: 14),
            GumboxButton(
              label: existing != null ? 'Save changes' : 'Save address',
              onPressed: () async {
                if (lineCtrl.text.trim().length < 5) {
                  store.showNotice('Enter a full address line.');
                  return;
                }
                final addr = CustomerAddress(
                  id: existing?.id ?? 0,
                  label: labelCtrl.text.trim(),
                  areaId: areaId,
                  addressLine: lineCtrl.text.trim(),
                  propertyType: propertyType,
                  landmark: landmarkCtrl.text.trim(),
                  contactMobile: mobileCtrl.text.trim(),
                );
                if (existing != null) {
                  await store.updateCustomerAddress(addr);
                } else {
                  await store.addCustomerAddress(addr);
                }
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showEditProfileSheet(BuildContext context, GumboxStore store) {
    final nameCtrl =
        TextEditingController(text: store.currentCustomer?.name ?? '');
    bool optIn = store.currentCustomer?.notificationOptIn ?? true;

    showGumboxSheet<void>(
      context,
      title: 'Edit profile',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GumboxField(
              label: 'Display name',
              child: TextField(controller: nameCtrl),
            ),
            const SizedBox(height: 10),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Receive service notifications'),
              value: optIn,
              onChanged: (v) => setState(() => optIn = v ?? true),
            ),
            const SizedBox(height: 12),
            GumboxButton(
              label: 'Save profile',
              onPressed: () async {
                final ok = await store.updateProfile(
                  displayName: nameCtrl.text.trim(),
                  notificationOptIn: optIn,
                );
                if (ok && ctx.mounted) Navigator.of(ctx).pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showChangePasswordSheet(BuildContext context, GumboxStore store) {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();

    showGumboxSheet<void>(
      context,
      title: 'Change password',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GumboxField(
            label: 'Current password',
            child: TextField(controller: currentCtrl, obscureText: true),
          ),
          const SizedBox(height: 10),
          GumboxField(
            label: 'New password (min 12 chars)',
            child: TextField(controller: newCtrl, obscureText: true),
          ),
          const SizedBox(height: 14),
          GumboxButton(
            label: 'Update password',
            onPressed: () async {
              final ok = await store.changePassword(
                currentPassword: currentCtrl.text,
                newPassword: newCtrl.text,
              );
              if (ok && ctx.mounted) Navigator.of(ctx).pop();
            },
          ),
        ],
      ),
    );
  }
}

class _AccountLinkRow extends StatelessWidget {
  const _AccountLinkRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: GumboxColors.soft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: GumboxIcon(icon, size: 18, color: GumboxColors.leaf),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: GumboxColors.ink,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: GumboxColors.muted),
          ],
        ),
      ),
    );
  }
}
