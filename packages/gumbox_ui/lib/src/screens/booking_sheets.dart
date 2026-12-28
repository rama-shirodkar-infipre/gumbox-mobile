import 'package:flutter/material.dart';
import '../copy.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';


part 'booking_detail_sheets.dart';

/// Shared booking card matching `.phone-frame .booking-card` in Gumbox_UI_Source.
class GumboxBookingCard extends StatelessWidget {
  const GumboxBookingCard({
    super.key,
    required this.booking,
    required this.isVendor,
    required this.onViewDetails,
    this.onPayNow,
  });

  final BookingRecord booking;
  final bool isVendor;
  final VoidCallback onViewDetails;
  final VoidCallback? onPayNow;

  @override
  Widget build(BuildContext context) {
    final canPay = !isVendor && booking.needsPayment && onPayNow != null;
    final subtitleParts = [
      GumboxCopy.formatDateTimeIst(booking.slotStart),
      booking.areaLabel,
      if (!isVendor && booking.vendorName != null) booking.vendorName!,
    ];

    return GumboxPanel(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GumboxTileIcon(booking.serviceCode, size: 33, iconSize: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking.serviceName,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '${booking.bookingCode} Â· ${booking.cityName}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: GumboxColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              GumboxPill(
                GumboxCopy.statusNames[booking.status] ?? booking.status,
                tone: GumboxPill.toneForStatus(booking.status),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            subtitleParts.join(' Â· '),
            style: const TextStyle(
              fontSize: 13.5,
              color: GumboxColors.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                GumboxCopy.formatRupee(booking.totalInr),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              Wrap(
                spacing: 6,
                children: [
                  GumboxButton(
                    label: 'View details',
                    variant: GumboxButtonVariant.secondary,
                    compact: true,
                    onPressed: onViewDetails,
                  ),
                  if (canPay)
                    GumboxButton(
                      label: 'Pay now',
                      compact: true,
                      onPressed: onPayNow,
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet for Book now / Book for later / Reschedule visit.
void showBookingFormSheet(
  BuildContext context, {
  required GumboxStore store,
  required ServiceItem service,
  String initialMode = 'LATER',
  BookingRecord? existing,
}) {
  showGumboxSheet<void>(
    context,
    title: existing != null ? 'Reschedule visit' : service.name,
    builder: (ctx) => _BookingFormBody(
      store: store,
      service: service,
      initialMode: initialMode,
      existing: existing,
    ),
  );
}

class _BookingFormBody extends StatefulWidget {
  const _BookingFormBody({
    required this.store,
    required this.service,
    required this.initialMode,
    this.existing,
  });

  final GumboxStore store;
  final ServiceItem service;
  final String initialMode;
  final BookingRecord? existing;

  @override
  State<_BookingFormBody> createState() => _BookingFormBodyState();
}

class _BookingFormBodyState extends State<_BookingFormBody> {
  late String _mode;
  late String _tier;
  late String _cityName;
  late int _areaId;
  late DateTime _visitDate;
  AvailableSlotMatch? _selectedSlot;
  List<AvailableSlotMatch> _liveMatches = [];
  bool _checkingLive = false;
  String _propertyType = 'HOME';
  bool _addressOpen = true;

  late final TextEditingController _address;
  late final TextEditingController _landmark;
  late final TextEditingController _contact;
  late final TextEditingController _instructions;
  late final TextEditingController _notes;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _mode = existing?.mode ?? widget.initialMode;
    _tier = existing?.tier ?? 'REGULAR';
    _cityName = existing?.cityName ?? widget.store.selectedCityName;
    final cityAreas = widget.store.areasForCity(_cityName);
    _areaId = existing?.areaId ?? (cityAreas.isNotEmpty ? cityAreas.first.id : 1);
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    _visitDate = existing != null && existing.slotStart.isAfter(DateTime.now())
        ? DateTime(
            existing.slotStart.year,
            existing.slotStart.month,
            existing.slotStart.day,
          )
        : DateTime(tomorrow.year, tomorrow.month, tomorrow.day);

    final addr = widget.store.addresses.firstOrNull;
    _address = TextEditingController(
      text: addr?.addressLine ?? '12 Sample Lane',
    );
    _landmark = TextEditingController(text: addr?.landmark ?? '');
    _contact = TextEditingController(
      text: widget.store.currentCustomer?.mobile ?? '9000000000',
    );
    _instructions = TextEditingController();
    _notes = TextEditingController(text: addr?.accessNotes ?? '');
  }

  @override
  void dispose() {
    _address.dispose();
    _landmark.dispose();
    _contact.dispose();
    _instructions.dispose();
    _notes.dispose();
    super.dispose();
  }

  List<AvailableSlotMatch> _computeMatches() {
    if (widget.store.isLiveApi && _liveMatches.isNotEmpty) {
      return _liveMatches;
    }
    final day = _mode == 'NOW' ? DateTime.now() : _visitDate;
    return widget.store.findAvailableVisits(
      service: widget.service,
      cityName: _cityName,
      areaId: _areaId,
      day: day,
      mode: _mode,
      excludeBookingId: widget.existing?.id,
    );
  }

  Future<void> _loadLiveSlots() async {
    if (!widget.store.isLiveApi) return;
    setState(() => _checkingLive = true);
    final slotStart = _mode == 'LATER'
        ? DateTime(_visitDate.year, _visitDate.month, _visitDate.day, 10, 0)
        : null;
    final found = await widget.store.fetchLiveAvailability(
      service: widget.service,
      areaId: _areaId,
      mode: _mode,
      tier: _tier,
      slotStart: slotStart,
    );
    if (!mounted) return;
    setState(() {
      _liveMatches = found;
      _selectedSlot = found.firstOrNull;
      _checkingLive = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cityAreas = widget.store.areasForCity(_cityName);
    final matches = _computeMatches();
    final chosen = _mode == 'NOW'
        ? matches.firstOrNull
        : (matches.where((m) => m.slotStart == _selectedSlot?.slotStart).firstOrNull ??
            matches.firstOrNull);
    final price = chosen == null
        ? null
        : (widget.existing?.amountInr ??
            widget.store.quoteForService(
              widget.service,
              _cityName,
              _tier,
              chosen.vendorId,
            ));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
                'When should the vendor arrive?',
                style: TextStyle(
                  color: GumboxColors.leaf,
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 16,
                children: [
                  _RadioOption(
                    label: 'Book now',
                    selected: _mode == 'NOW',
                    onTap: () => setState(() {
                      _mode = 'NOW';
                      _selectedSlot = null;
                    }),
                  ),
                  _RadioOption(
                    label: 'Book for later',
                    selected: _mode == 'LATER',
                    onTap: () => setState(() {
                      _mode = 'LATER';
                      _selectedSlot = null;
                    }),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: GumboxField(
                label: 'Service area',
                child: GumboxDropdown<int>(
                  value: _areaId,
                  items: cityAreas
                      .map((a) => DropdownMenuItem(value: a.id, child: Text(a.label)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() {
                        _areaId = v;
                        _selectedSlot = null;
                      });
                    }
                  },
                ),
              ),
            ),
            if (widget.existing == null) ...[
              const SizedBox(width: 10),
              Expanded(
                child: GumboxField(
                  label: 'Service tier',
                  child: GumboxDropdown<String>(
                    value: _tier,
                    items: const [
                      DropdownMenuItem(value: 'REGULAR', child: Text('Regular')),
                      DropdownMenuItem(value: 'PREMIUM', child: Text('Premium')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _tier = v);
                    },
                  ),
                ),
              ),
            ],
          ],
        ),
        if (_mode == 'LATER') ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: GumboxField(
                  label: 'Visit date',
                  child: InkWell(
                    onTap: () async {
                      final now = DateTime.now();
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _visitDate,
                        firstDate: DateTime(now.year, now.month, now.day),
                        lastDate: now.add(const Duration(days: 30)),
                      );
                      if (picked != null) {
                        setState(() {
                          _visitDate = picked;
                          _selectedSlot = null;
                        });
                      }
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        suffixIcon: Icon(
                          Icons.calendar_today_outlined,
                          size: 18,
                          color: GumboxColors.leaf,
                        ),
                      ),
                      child: Text(GumboxCopy.formatDate(_visitDate)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GumboxField(
                  label: 'Available time (IST)',
                  child: GumboxDropdown<DateTime>(
                    value: chosen?.slotStart,
                    items: matches.isEmpty
                        ? const [
                            DropdownMenuItem(
                              value: null,
                              child: Text('No times'),
                            ),
                          ]
                        : matches
                            .map((m) => DropdownMenuItem(
                                  value: m.slotStart,
                                  child: Text(
                                    GumboxCopy.formatTime12(
                                      m.slotStart.hour,
                                      m.slotStart.minute,
                                    ),
                                  ),
                                ))
                            .toList(),
                    onChanged: (dt) {
                      if (dt == null) return;
                      setState(() {
                        _selectedSlot = matches
                            .where((m) => m.slotStart == dt)
                            .firstOrNull;
                      });
                    },
                  ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        if (widget.store.isLiveApi) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: GumboxButton(
              label: _checkingLive ? 'Checking slotsâ€¦' : 'Check live availability',
              variant: GumboxButtonVariant.secondary,
              compact: true,
              onPressed: _checkingLive ? null : _loadLiveSlots,
            ),
          ),
          const SizedBox(height: 8),
        ],
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          decoration: BoxDecoration(
            color: GumboxColors.visitSummaryBg,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            chosen != null
                ? '${chosen.vendorName} Â· ${GumboxCopy.formatTime12(chosen.slotStart.hour, chosen.slotStart.minute)} Â· ${widget.service.durationMinutes} min'
                : (_mode == 'NOW'
                    ? 'No immediate visits available. Choose Book for later.'
                    : 'No available visits on this date. Try another day or area.'),
            style: const TextStyle(fontSize: 13.5, color: GumboxColors.ink),
          ),
        ),
        if (widget.existing == null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
            decoration: BoxDecoration(
              border: Border.all(color: GumboxColors.line),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                InkWell(
                  onTap: () => setState(() => _addressOpen = !_addressOpen),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Icon(
                          _addressOpen ? Icons.arrow_drop_down : Icons.arrow_right,
                          color: GumboxColors.leaf,
                        ),
                        const Text(
                          'Service address',
                          style: TextStyle(
                            color: GumboxColors.leaf,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_addressOpen) ...[
                  const SizedBox(height: 4),
                  GumboxField(
                    label: 'Address line',
                    child: TextField(controller: _address),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: GumboxField(
                          label: 'Landmark',
                          child: TextField(controller: _landmark),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: GumboxField(
                          label: 'Contact mobile',
                          child: TextField(
                            controller: _contact,
                            keyboardType: TextInputType.phone,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  GumboxField(
                    label: 'Service instructions',
                    child: TextField(controller: _instructions),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: GumboxField(
                          label: 'Property type',
                          child: GumboxDropdown<String>(
                            value: _propertyType,
                            items: GumboxCopy.propertyTypes
                                .map((t) => DropdownMenuItem(
                                      value: t,
                                      child: Text(GumboxCopy.formatPropertyType(t)),
                                    ))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setState(() => _propertyType = v);
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: GumboxField(
                          label: 'Access notes',
                          child: TextField(controller: _notes),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        const Divider(height: 1),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              widget.existing != null
                  ? 'Original booking price'
                  : 'Booking price',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            Text(
              price == null ? 'â€”' : GumboxCopy.formatRupee(price),
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        GumboxButton(
          label: widget.existing != null
              ? 'Save new visit time'
              : 'Confirm booking',
          fullWidth: true,
          onPressed: chosen == null
              ? null
              : () async {
                  if (widget.existing != null) {
                    await widget.store.rescheduleBooking(
                      booking: widget.existing!,
                      service: widget.service,
                      areaId: _areaId,
                      mode: _mode,
                      slot: chosen,
                    );
                    if (context.mounted) Navigator.of(context).pop();
                    return;
                  }
                  if (_address.text.trim().isEmpty) {
                    widget.store.showNotice(
                      'Enter the address for the service visit.',
                    );
                    return;
                  }
                  final created = await widget.store.confirmBooking(
                    service: widget.service,
                    cityName: _cityName,
                    areaId: _areaId,
                    mode: _mode,
                    tier: _tier,
                    slot: chosen,
                    addressLine: _address.text.trim(),
                    propertyType: _propertyType,
                    contactMobile: _contact.text.trim(),
                    landmark: _landmark.text.trim(),
                    accessNotes: _notes.text.trim(),
                    instructions: _instructions.text.trim(),
                  );
                  if (created != null && context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
        ),
      ],
    );
  }
}

class _RadioOption extends StatelessWidget {
  const _RadioOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: selected ? GumboxColors.leaf : GumboxColors.muted,
              size: 20,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}

/// Booking details bottom sheet for both Customer and Vendor apps.
