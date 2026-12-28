part of 'vendor_screens.dart';

class VendorMoreScreen extends StatelessWidget {
  const VendorMoreScreen({super.key, required this.store});

  final GumboxStore store;

  @override
  Widget build(BuildContext context) {
    final vendor = store.activeVendor;
    final links = <(String, String, String)>[
      ('tools', 'Services & rates', 'services'),
      ('cash', 'Earnings', 'earnings'),
      ('star', 'Subscriptions', 'subscriptions'),
      ('people', 'Application status', 'application'),
      ('people', 'Register another vendor', 'register'),
      ('people', 'Edit profile', 'edit-profile'),
      ('check', 'Change password', 'change-password'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GumboxPageTitle(
          eyebrow: 'Vendor app',
          title: 'Vendor account',
          subtitle: vendor.name,
        ),
        GumboxPanel(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              for (var i = 0; i < links.length; i++) ...[
                InkWell(
                  onTap: () {
                    if (links[i].$3 == 'register') {
                      store.openVendorRegister();
                    } else if (links[i].$3 == 'edit-profile') {
                      _showVendorProfileSheet(context, store);
                    } else if (links[i].$3 == 'change-password') {
                      _showVendorPasswordSheet(context, store);
                    } else {
                      store.openVendorSubPage(links[i].$3);
                    }
                  },
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        GumboxIcon(
                          links[i].$1,
                          size: 20,
                          color: GumboxColors.leaf,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            links[i].$2,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Icon(Icons.chevron_right, color: GumboxColors.muted),
                      ],
                    ),
                  ),
                ),
                if (i < links.length - 1) const Divider(height: 1),
              ],
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    GumboxButton(
                      label: 'Sign out',
                      variant: GumboxButtonVariant.secondary,
                      onPressed: store.signOut,
                    ),
                    GumboxButton(
                      label: 'Reset demo',
                      variant: GumboxButtonVariant.secondary,
                      onPressed: () =>
                          showResetDemoSheet(context, store.resetDemo),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
  void _showVendorProfileSheet(BuildContext context, GumboxStore store) {
    final nameCtrl = TextEditingController(text: store.activeVendor.ownerName);
    showGumboxSheet<void>(
      context,
      title: 'Edit profile',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GumboxField(
            label: 'Display name',
            child: TextField(controller: nameCtrl),
          ),
          const SizedBox(height: 14),
          GumboxButton(
            label: 'Save profile',
            onPressed: () async {
              final ok = await store.updateProfile(
                displayName: nameCtrl.text.trim(),
              );
              if (ok && ctx.mounted) Navigator.of(ctx).pop();
            },
          ),
        ],
      ),
    );
  }

  void _showVendorPasswordSheet(BuildContext context, GumboxStore store) {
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

class VendorSubPageBackBar extends StatelessWidget {
  const VendorSubPageBackBar({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: TextButton.icon(
          onPressed: onBack,
          style: TextButton.styleFrom(
            foregroundColor: GumboxColors.leaf,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          ),
          icon: const Icon(Icons.arrow_back, size: 18),
          label: const Text(
            'Back to account',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}

class VendorServicesScreen extends StatelessWidget {
  const VendorServicesScreen({super.key, required this.store});

  final GumboxStore store;

  @override
  Widget build(BuildContext context) {
    final vendor = store.activeVendor;
    final offered = store.services
        .where((s) => vendor.serviceIds.contains(s.id))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VendorSubPageBackBar(onBack: () => store.openVendorSubPage(null)),
        const GumboxPageTitle(
          eyebrow: 'Vendor app',
          title: 'Services & rates',
          subtitle:
              'Submit a rate for admin approval. The approved rate applies to new bookings.',
        ),
        GumboxPanel(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${vendor.cityName} price list',
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              if (offered.isEmpty)
                const GumboxEmpty('No services configured for this vendor.')
              else
                GumboxDataTable(
                  headers: const ['Service', 'Regular', 'Premium', 'Rate request'],
                  rows: [
                    for (final s in offered)
                      _serviceRow(context, vendor, s),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _serviceRow(
    BuildContext context,
    VendorProfile vendor,
    ServiceItem s,
  ) {
    final requests = store.rateRequests
        .where((r) => r.vendorId == vendor.id && r.serviceId == s.id)
        .toList();
    final approved =
        requests.where((r) => r.status == 'APPROVED').firstOrNull;
    final base = s.ratesFor(vendor.cityName);

    return [
      Text(s.name),
      Text(GumboxCopy.formatRupee(approved?.regularInr ?? base.$1)),
      Text(GumboxCopy.formatRupee(approved?.premiumInr ?? base.$2)),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (requests.isNotEmpty) ...[
            GumboxPill(
              requests.first.status == 'APPROVED'
                  ? 'Approved'
                  : requests.first.status == 'PENDING'
                      ? 'Pending'
                      : 'Rejected',
              tone: GumboxPill.toneForStatus(requests.first.status),
            ),
            const SizedBox(width: 6),
          ],
          GumboxButton(
            label: 'Propose rate',
            variant: GumboxButtonVariant.secondary,
            compact: true,
            onPressed: () => _showProposeRateSheet(context, vendor, s),
          ),
        ],
      ),
    ];
  }

  void _showProposeRateSheet(
    BuildContext context,
    VendorProfile vendor,
    ServiceItem service,
  ) {
    if (store.rateRequests.any((r) =>
        r.vendorId == vendor.id &&
        r.serviceId == service.id &&
        r.status == 'PENDING')) {
      store.showNotice('A proposal for this service is already pending.');
      return;
    }
    final base = service.ratesFor(vendor.cityName);
    final regCtrl = TextEditingController(text: base.$1.toString());
    final premCtrl = TextEditingController(text: base.$2.toString());

    showGumboxSheet<void>(
      context,
      title: 'Propose a rate',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${service.name} Â· ${vendor.cityName}',
            style: const TextStyle(color: GumboxColors.muted),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: GumboxField(
                  label: 'Regular (â‚¹)',
                  child: TextField(
                    controller: regCtrl,
                    keyboardType: TextInputType.number,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GumboxField(
                  label: 'Premium (â‚¹)',
                  child: TextField(
                    controller: premCtrl,
                    keyboardType: TextInputType.number,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          GumboxButton(
            label: 'Submit for approval',
            onPressed: () async {
              final reg = int.tryParse(regCtrl.text.trim()) ?? 0;
              final prem = int.tryParse(premCtrl.text.trim()) ?? 0;
              if (reg < 1 || prem < reg) {
                store.showNotice(
                  'Premium rate must be greater than or equal to Regular rate.',
                );
                return;
              }
              Navigator.of(ctx).pop();
              await store.proposeRate(
                serviceId: service.id,
                regularInr: reg,
                premiumInr: prem,
              );
            },
          ),
        ],
      ),
    );
  }
}

class VendorEarningsScreen extends StatelessWidget {
  const VendorEarningsScreen({super.key, required this.store});

  final GumboxStore store;

  @override
  Widget build(BuildContext context) {
    final useLive = store.isLiveApi && store.vendorEarnings.isNotEmpty;
    final paidJobs = store.vendorJobs.where((b) => b.paid).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VendorSubPageBackBar(onBack: () => store.openVendorSubPage(null)),
        const GumboxPageTitle(
          eyebrow: 'Vendor app',
          title: 'Earnings',
          subtitle: 'Review direct collections and Gumbox settlements.',
        ),
        GumboxPanel(
          padding: const EdgeInsets.all(14),
          child: useLive
              ? GumboxDataTable(
                  headers: const ['Booking', 'Recipient', 'Your amount', 'Payout'],
                  rows: [
                    for (final r in store.vendorEarnings)
                      [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              r.bookingCode,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              r.paymentStatus,
                              style: const TextStyle(
                                fontSize: 12,
                                color: GumboxColors.muted,
                              ),
                            ),
                          ],
                        ),
                        Text(r.isDirect ? 'Vendor' : 'Gumbox'),
                        Text(GumboxCopy.formatRupee(r.displayNetInr)),
                        Text(r.payoutLabel),
                      ],
                  ],
                )
              : (paidJobs.isEmpty
                  ? const GumboxEmpty('No transactions to display.')
                  : GumboxDataTable(
                      headers: const ['Booking', 'Recipient', 'Your amount', 'Payout'],
                      rows: [
                        for (final b in paidJobs)
                          [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  b.bookingCode,
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  b.gateway ?? 'Demo gateway',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: GumboxColors.muted,
                                  ),
                                ),
                              ],
                            ),
                            Text(b.isDirect ? 'Vendor' : 'Gumbox'),
                            Text(GumboxCopy.formatRupee(b.vendorNetInr)),
                            Text(b.settlementLabel),
                          ],
                      ],
                    )),
        ),
      ],
    );
  }
}

