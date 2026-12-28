import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../copy.dart';
import '../icons.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'booking_sheets.dart';
import 'vendor_registration_screen.dart';


part 'vendor_account_screens.dart';
part 'vendor_business_screens.dart';

class VendorOverviewScreen extends StatelessWidget {
  const VendorOverviewScreen({super.key, required this.store});

  final GumboxStore store;

  @override
  Widget build(BuildContext context) {
    final vendor = store.activeVendor;
    if (vendor == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const GumboxPageTitle(
            eyebrow: 'Vendor app',
            title: 'No business profile yet',
            subtitle: 'Complete your vendor registration to start receiving jobs.',
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: GumboxButton(
              label: 'Register your business',
              onPressed: () => store.openVendorRegister(),
            ),
          ),
        ],
      );
    }
    final jobs = store.vendorJobs;
    final activeJobs = jobs
        .where((b) =>
            const ['CONFIRMED', 'EN_ROUTE', 'IN_PROGRESS'].contains(b.status))
        .toList();
    final completedCount = jobs.where((b) => b.status == 'COMPLETED').length;
    final pendingPayout = jobs
        .where((b) =>
            b.paid &&
            !b.refunded &&
            !b.isDirect &&
            b.payoutBatch == null &&
            b.status == 'COMPLETED')
        .fold<int>(0, (sum, b) => sum + b.vendorNetInr);

    final statusText = vendor.isSchedulable
        ? 'Online and accepting bookings'
        : (!vendor.isApproved
            ? 'Registration under review'
            : (!vendor.hasActiveSubscription
                ? 'Subscription required'
                : 'Offline'));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (store.vendors.length > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Row(
              children: [
                const GumboxIcon('people', size: 20, color: GumboxColors.leaf),
                const SizedBox(width: 8),
                Expanded(
                  child: GumboxDropdown<String>(
                    value: vendor.id,
                    items: store.vendors
                        .map((v) => DropdownMenuItem(value: v.id, child: Text(v.name)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) store.selectVendor(v);
                    },
                  ),
                ),
              ],
            ),
          ),
        // Vendor hero card matching `.phone-frame .vendor-hero`
        GumboxHeroCard(
          padding: const EdgeInsets.all(16),
          borderRadius: 13,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${vendor.cityName.toUpperCase()} · ${vendor.displayTier.toUpperCase()}',
                      style: const TextStyle(
                        color: GumboxColors.lime,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      vendor.name,
                      style: const TextStyle(
                        color: GumboxColors.white,
                        fontSize: 27,
                        height: 1.05,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.1,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      statusText,
                      style: const TextStyle(
                        color: GumboxColors.darkMuted,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              GumboxButton(
                label: vendor.isOnline ? 'Go offline' : 'Go online',
                variant: GumboxButtonVariant.light,
                compact: true,
                leading: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: vendor.isOnline
                        ? GumboxColors.onlineDot
                        : GumboxColors.muted,
                    shape: BoxShape.circle,
                  ),
                ),
                onPressed: store.toggleVendorOnline,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // 3-tile metric strip matching `.metric-strip` with icons
        Row(
          children: [
            _MetricTile(
              icon: 'jobs',
              label: 'Active jobs',
              value: '${activeJobs.length}',
            ),
            const SizedBox(width: 6),
            _MetricTile(
              icon: 'check',
              label: 'Completed',
              value: '$completedCount',
            ),
            const SizedBox(width: 6),
            _MetricTile(
              icon: 'cash',
              label: 'Pending payout',
              value: GumboxCopy.formatRupee(pendingPayout),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Upcoming jobs',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
              ),
            ),
            TextButton(
              onPressed: () => store.setTab(1),
              style: TextButton.styleFrom(
                foregroundColor: GumboxColors.leaf,
                textStyle: const TextStyle(fontWeight: FontWeight.w700),
              ),
              child: const Text('View jobs'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (activeJobs.isEmpty)
          const GumboxEmpty(
            'New assigned visits will appear here automatically.',
            icon: 'jobs',
            title: 'No upcoming visits',
          )
        else
          for (final b in activeJobs.take(2)) ...[
            GumboxBookingCard(
              booking: b,
              isVendor: true,
              onViewDetails: () =>
                  showBookingDetailSheet(context, store: store, booking: b),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final String icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: GumboxColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: GumboxColors.line),
          boxShadow: const [GumboxColors.cardShadow],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: GumboxColors.soft,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: GumboxIcon(icon, size: 15, color: GumboxColors.leaf),
              ),
            ),
            const SizedBox(height: 7),
            Text(
              value,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: GumboxColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class VendorJobsScreen extends StatelessWidget {
  const VendorJobsScreen({super.key, required this.store});

  final GumboxStore store;

  @override
  Widget build(BuildContext context) {
    final filtered = store.filterBookings(store.vendorJobs);
    final shown = filtered.take(store.bookingLimit).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const GumboxPageTitle(
          eyebrow: 'Vendor app',
          title: 'Jobs',
          subtitle: 'Assigned visits are ready to fulfil.',
        ),
        GumboxSegmentedControl<String>(
          value: store.bookingStatusFilter,
          options: const [
            ('active', 'Upcoming'),
            ('past', 'Past visits'),
            ('all', 'All'),
          ],
          onChanged: store.setBookingStatusFilter,
        ),
        const SizedBox(height: 12),
        if (shown.isEmpty)
          const GumboxEmpty(
            'Assigned jobs in this category will appear here.',
            icon: 'jobs',
            title: 'No jobs in this view',
          )
        else ...[
          for (final b in shown) ...[
            GumboxBookingCard(
              booking: b,
              isVendor: true,
              onViewDetails: () =>
                  showBookingDetailSheet(context, store: store, booking: b),
            ),
            const SizedBox(height: 8),
          ],
          if (filtered.length > store.bookingLimit)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: GumboxButton(
                label: 'Show more bookings',
                variant: GumboxButtonVariant.secondary,
                fullWidth: true,
                onPressed: store.loadMoreBookings,
              ),
            ),
        ],
      ],
    );
  }
}

class VendorAvailabilityScreen extends StatelessWidget {
  const VendorAvailabilityScreen({super.key, required this.store});

  final GumboxStore store;

  @override
  Widget build(BuildContext context) {
    final vendor = store.activeVendor;
    if (vendor == null) {
      return const GumboxEmpty('Register a business to manage availability.');
    }
    final sched = vendor.schedule;
    final coverageText = vendor.coverageAreaIds.isEmpty
        ? 'No service areas selected'
        : vendor.coverageAreaIds.map(store.areaLabelById).join(', ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const GumboxPageTitle(
          eyebrow: 'Vendor app',
          title: 'Availability',
          subtitle: 'Set the hours, days and service areas you can cover.',
        ),
        GumboxPanel(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Availability',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                '${GumboxCopy.formatLocalTime12(sched.startLocal)}–${GumboxCopy.formatLocalTime12(sched.endLocal)} IST · ${sched.isoWeekdays.length} working days · ${sched.allowImmediate ? 'Immediate bookings on' : 'Scheduled bookings only'}',
                style: const TextStyle(color: GumboxColors.muted, height: 1.45),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: GumboxButton(
                      label: vendor.isOnline ? 'Go offline' : 'Go online',
                      fullWidth: true,
                      onPressed: store.toggleVendorOnline,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GumboxButton(
                      label: 'Working hours',
                      variant: GumboxButtonVariant.secondary,
                      fullWidth: true,
                      onPressed: () =>
                          _showWorkingHoursSheet(context, store, vendor),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GumboxPanel(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Blocked slots',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                  GumboxButton(
                    label: 'Block time',
                    variant: GumboxButtonVariant.secondary,
                    compact: true,
                    onPressed: () =>
                        _showAddBlackoutSheet(context, store, vendor),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (sched.blackoutItems.isEmpty)
                const Text(
                  'No upcoming blocked times.',
                  style: TextStyle(color: GumboxColors.muted, fontSize: 13.5),
                )
              else
                for (var i = 0; i < sched.blackoutItems.length; i++) ...[
                  if (i > 0) const Divider(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${GumboxCopy.formatDateTimeIst(sched.blackoutItems[i].startAt)} – ${GumboxCopy.formatTime12Ist(sched.blackoutItems[i].endAt)} IST',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            if (sched.blackoutItems[i].reason.isNotEmpty)
                              Text(
                                sched.blackoutItems[i].reason,
                                style: const TextStyle(
                                  color: GumboxColors.muted,
                                  fontSize: 12.5,
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove block',
                        onPressed: () async {
                          final next = List<VendorBlackout>.from(
                            sched.blackoutItems,
                          )..removeAt(i);
                          await store.saveVendorBlackouts(next);
                        },
                        icon: const Icon(
                          Icons.delete_outline,
                          color: GumboxColors.dangerInk,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        GumboxPanel(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Services & coverage',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                '${vendor.serviceIds.length} categories · $coverageText',
                style: const TextStyle(color: GumboxColors.muted, height: 1.45),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: GumboxButton(
                      label: 'Edit coverage',
                      variant: GumboxButtonVariant.secondary,
                      fullWidth: true,
                      onPressed: () =>
                          _showCoverageSheet(context, store, vendor),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GumboxButton(
                      label: 'Edit details',
                      variant: GumboxButtonVariant.secondary,
                      fullWidth: true,
                      onPressed: () => showVendorEditSheet(
                        context,
                        store: store,
                        vendor: vendor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              GumboxButton(
                label: 'Refresh from API',
                variant: GumboxButtonVariant.secondary,
                compact: true,
                fullWidth: true,
                onPressed: store.refreshVendorWorkspace,
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showWorkingHoursSheet(
    BuildContext context,
    GumboxStore store,
    VendorProfile vendor,
  ) {
    final startCtrl = TextEditingController(text: vendor.schedule.startLocal);
    final endCtrl = TextEditingController(text: vendor.schedule.endLocal);
    final days = Set<int>.from(vendor.schedule.isoWeekdays);
    bool allowImmediate = vendor.schedule.allowImmediate;

    showGumboxSheet<void>(
      context,
      title: 'Working hours and availability',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: GumboxField(
                    label: 'Work starts (IST)',
                    child: TextField(controller: startCtrl),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GumboxField(
                    label: 'Work ends (IST)',
                    child: TextField(controller: endCtrl),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                border: Border.all(color: GumboxColors.line),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Working days',
                    style: TextStyle(
                      color: GumboxColors.leaf,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Wrap(
                    children: [
                      for (var i = 0; i < GumboxCopy.weekDays.length; i++)
                        _InlineCheckbox(
                          label: GumboxCopy.weekDays[i],
                          checked: days.contains(i + 1),
                          onChanged: (v) => setState(() {
                            if (v) {
                              days.add(i + 1);
                            } else {
                              days.remove(i + 1);
                            }
                          }),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            _InlineCheckbox(
              label: 'Accept immediate bookings',
              checked: allowImmediate,
              onChanged: (v) => setState(() => allowImmediate = v),
            ),
            const SizedBox(height: 14),
            GumboxButton(
              label: 'Save working hours',
              onPressed: () async {
                final s = startCtrl.text.trim();
                final e = endCtrl.text.trim();
                if (e.compareTo(s) <= 0 || days.isEmpty) {
                  store.showNotice(
                    'Select working days and an end time after start time.',
                  );
                  return;
                }
                Navigator.of(ctx).pop();
                await store.saveVendorSchedule(
                  vendor.schedule.copyWith(
                    startLocal: s,
                    endLocal: e,
                    isoWeekdays: days.toList()..sort(),
                    allowImmediate: allowImmediate,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showAddBlackoutSheet(
    BuildContext context,
    GumboxStore store,
    VendorProfile vendor,
  ) {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    DateTime pickedDate = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
    TimeOfDay startTime = const TimeOfDay(hour: 10, minute: 0);
    TimeOfDay endTime = const TimeOfDay(hour: 14, minute: 0);
    final reasonCtrl = TextEditingController();

    String fmtTod(TimeOfDay t) => GumboxCopy.formatTime12(t.hour, t.minute);

    showGumboxSheet<void>(
      context,
      title: 'Block unavailable time',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GumboxField(
              label: 'Date',
              child: InkWell(
                onTap: () async {
                  final now = DateTime.now();
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: pickedDate,
                    firstDate: DateTime(now.year, now.month, now.day),
                    lastDate: now.add(const Duration(days: 90)),
                  );
                  if (picked != null) setState(() => pickedDate = picked);
                },
                child: InputDecorator(
                  decoration: const InputDecoration(
                    suffixIcon: Icon(
                      Icons.calendar_today_outlined,
                      size: 18,
                      color: GumboxColors.leaf,
                    ),
                  ),
                  child: Text(GumboxCopy.formatDate(pickedDate)),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: GumboxField(
                    label: 'Start (IST)',
                    child: InkWell(
                      onTap: () async {
                        final t = await showTimePicker(
                          context: ctx,
                          initialTime: startTime,
                        );
                        if (t != null) setState(() => startTime = t);
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(),
                        child: Text(fmtTod(startTime)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GumboxField(
                    label: 'End (IST)',
                    child: InkWell(
                      onTap: () async {
                        final t = await showTimePicker(
                          context: ctx,
                          initialTime: endTime,
                        );
                        if (t != null) setState(() => endTime = t);
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(),
                        child: Text(fmtTod(endTime)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            GumboxField(
              label: 'Reason (optional)',
              child: TextField(
                controller: reasonCtrl,
                maxLength: 140,
                decoration: const InputDecoration(
                  hintText: 'e.g., Team training or holiday',
                ),
              ),
            ),
            const SizedBox(height: 12),
            GumboxButton(
              label: 'Save blocked time',
              fullWidth: true,
              onPressed: () async {
                final startLocal = DateTime(
                  pickedDate.year,
                  pickedDate.month,
                  pickedDate.day,
                  startTime.hour,
                  startTime.minute,
                );
                final endLocal = DateTime(
                  pickedDate.year,
                  pickedDate.month,
                  pickedDate.day,
                  endTime.hour,
                  endTime.minute,
                );
                if (!startLocal.isBefore(endLocal)) {
                  store.showNotice('End time must be after start time.');
                  return;
                }
                if (!startLocal.toUtc().isAfter(DateTime.now().toUtc())) {
                  store.showNotice('Choose a future date and time.');
                  return;
                }
                final next = [
                  ...vendor.schedule.blackoutItems,
                  VendorBlackout(
                    startAt: startLocal.toUtc(),
                    endAt: endLocal.toUtc(),
                    reason: reasonCtrl.text.trim(),
                  ),
                ];
                final ok = await store.saveVendorBlackouts(next);
                if (ok && ctx.mounted) Navigator.of(ctx).pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showCoverageSheet(
    BuildContext context,
    GumboxStore store,
    VendorProfile vendor,
  ) {
    final cityAreas = store.areasForCity(vendor.cityName);
    int primaryAreaId = vendor.primaryAreaId;
    final coverage = Set<int>.from(vendor.coverageAreaIds);
    final selectedServices = Set<int>.from(vendor.serviceIds);

    showGumboxSheet<void>(
      context,
      title: 'Service coverage',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GumboxField(
              label: 'Primary area',
              child: GumboxDropdown<int>(
                value: primaryAreaId,
                items: cityAreas
                    .map((a) => DropdownMenuItem(value: a.id, child: Text(a.label)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => primaryAreaId = v);
                },
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                border: Border.all(color: GumboxColors.line),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Areas served',
                    style: TextStyle(
                      color: GumboxColors.leaf,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Wrap(
                    children: [
                      for (final a in cityAreas)
                        _InlineCheckbox(
                          label: a.label,
                          checked: coverage.contains(a.id),
                          onChanged: (v) => setState(() {
                            if (v) {
                              coverage.add(a.id);
                            } else {
                              coverage.remove(a.id);
                            }
                          }),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                border: Border.all(color: GumboxColors.line),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Service categories',
                    style: TextStyle(
                      color: GumboxColors.leaf,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Wrap(
                    children: [
                      for (final s in store.services)
                        _InlineCheckbox(
                          label: s.category,
                          checked: selectedServices.contains(s.id),
                          onChanged: (v) => setState(() {
                            if (v) {
                              selectedServices.add(s.id);
                            } else {
                              selectedServices.remove(s.id);
                            }
                          }),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            GumboxButton(
              label: 'Save coverage',
              onPressed: () async {
                Navigator.of(ctx).pop();
                await store.saveVendorCoverage(
                  primaryAreaId: primaryAreaId,
                  coverageAreaIds: coverage.toList(),
                  serviceIds: selectedServices.toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}


class _InlineCheckbox extends StatelessWidget {
  const _InlineCheckbox({
    required this.label,
    required this.checked,
    required this.onChanged,
  });

  final String label;
  final bool checked;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!checked),
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.only(right: 12, top: 4, bottom: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: Checkbox(
                value: checked,
                onChanged: (v) => onChanged(v ?? false),
              ),
            ),
            const SizedBox(width: 6),
            Text(label, style: const TextStyle(fontSize: 13.5)),
          ],
        ),
      ),
    );
  }
}
