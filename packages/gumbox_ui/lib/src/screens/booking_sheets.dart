import 'dart:async';
import 'package:flutter/material.dart';
import '../copy.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';


part 'booking_detail_sheets.dart';
part 'vendor_public_profile_sheet.dart';

/// Shared booking card matching `.phone-frame .booking-card` in Gumbox_UI_Source.
class GumboxBookingCard extends StatelessWidget {
  const GumboxBookingCard({
    super.key,
    required this.booking,
    required this.isVendor,
    required this.onViewDetails,
    this.onPayNow,
    this.onReviewExtra,
  });

  final BookingRecord booking;
  final bool isVendor;
  final VoidCallback onViewDetails;
  final VoidCallback? onPayNow;
  final VoidCallback? onReviewExtra;

  @override
  Widget build(BuildContext context) {
    final hasPendingExtra = booking.extra?.status == 'PENDING';
    final canPay = !isVendor && booking.needsPayment && onPayNow != null;
    final canReviewExtra = !isVendor && hasPendingExtra;
    final vendorRating = booking.vendorAvgRating == null
        ? null
        : '★ ${booking.vendorAvgRating!.toStringAsFixed(1)}';
    final subtitleParts = [
      GumboxCopy.formatDateTimeIst(booking.slotStart),
      booking.areaLabel,
      if (!isVendor && booking.vendorName != null)
        '${booking.vendorName!}${vendorRating != null ? ' ($vendorRating)' : ''}',
    ];

    final accentColor = switch (booking.status) {
      'UNMATCHED' || 'PENDING' => GumboxColors.accentWarmBorder,
      'CANCELLED' || 'REJECTED' || 'NO_SHOW' => GumboxColors.dangerInk,
      _ => GumboxColors.leaf,
    };

    return Container(
      decoration: BoxDecoration(
        color: GumboxColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: GumboxColors.line),
        boxShadow: const [GumboxColors.cardShadow],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: accentColor),
              Expanded(
                child: Padding(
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
                      '${booking.bookingCode} · ${booking.cityName}',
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
            subtitleParts.join(' · '),
            style: const TextStyle(
              fontSize: 13.5,
              color: GumboxColors.muted,
              height: 1.4,
            ),
          ),
          if (hasPendingExtra) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: GumboxColors.pillWarmBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: GumboxColors.accentWarmBorder),
              ),
              child: Text(
                'Extra charge requested: ${GumboxCopy.formatRupee(booking.extra!.amountInr)} · '
                '${GumboxCopy.formatExtraReason(booking.extra!.reasonCode)}'
                '${booking.extra!.notes.isNotEmpty ? ' — "${booking.extra!.notes}"' : ''}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: GumboxColors.pillWarmInk,
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    GumboxCopy.formatRupee(booking.totalInr),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  if (booking.paid && !booking.refunded) ...[
                    const SizedBox(width: 6),
                    const GumboxPill('Paid'),
                  ],
                ],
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
                  if (canReviewExtra)
                    GumboxButton(
                      label: 'Review ${GumboxCopy.formatRupee(booking.extra!.amountInr)}',
                      compact: true,
                      onPressed: onReviewExtra ?? onViewDetails,
                    )
                  else if (canPay)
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
                ),
              ),
            ],
          ),
        ),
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
  BookingQuote? _quote;
  Timer? _quoteTimer;
  bool _checkingLive = false;
  String _propertyType = 'HOME';
  bool _addressOpen = true;

  late final TextEditingController _address;
  late final TextEditingController _landmark;
  late final TextEditingController _contact;
  late final TextEditingController _instructions;
  late final TextEditingController _notes;
  late ServiceItem _service;

  @override
  void initState() {
    super.initState();
    _service = widget.service;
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
    _address = TextEditingController(text: addr?.addressLine ?? '');
    _landmark = TextEditingController(text: addr?.landmark ?? '');
    _contact = TextEditingController(
      text: widget.store.currentCustomer?.mobile.replaceFirst('+91', '') ?? '',
    );
    _instructions = TextEditingController();
    _notes = TextEditingController(text: addr?.accessNotes ?? '');
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final updated = await widget.store.refreshServiceDetail(_service);
      if (mounted && updated != null) {
        setState(() => _service = updated);
      }
      if (mounted) _loadLiveSlots();
    });
  }

  @override
  void dispose() {
    _quoteTimer?.cancel();
    _address.dispose();
    _landmark.dispose();
    _contact.dispose();
    _instructions.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _clearQuote() {
    _quoteTimer?.cancel();
    _quote = null;
  }

  Future<void> _fetchQuote(AvailableSlotMatch chosen) async {
    final q = await widget.store.createBookingQuotePreview(
      service: widget.service,
      areaId: _areaId,
      mode: _mode,
      tier: _tier,
      slotStart: chosen.slotStart,
    );
    if (!mounted || q == null) return;
    _quoteTimer?.cancel();
    setState(() => _quote = q);
    _quoteTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _quote == null || _quote!.isExpired) {
        t.cancel();
      }
      if (mounted) setState(() {});
    });
  }

  List<AvailableSlotMatch> _computeMatches() => _liveMatches;

  Future<void> _loadLiveSlots() async {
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
    final liveRates = _service.ratesFor(_cityName);
    final price = chosen == null
        ? (liveRates == null
            ? null
            : (_tier == 'PREMIUM' ? liveRates.$2 : liveRates.$1))
        : (widget.existing?.amountInr ?? chosen.amountInr);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GumboxSegmentedControl<String>(
          value: _mode,
          options: const [
            ('NOW', 'Book now'),
            ('LATER', 'Book for later'),
          ],
          onChanged: (v) {
            setState(() {
              _mode = v;
              _selectedSlot = null;
              _clearQuote();
            });
            _loadLiveSlots();
          },
        ),
        const SizedBox(height: 12),
        if (widget.existing == null && widget.store.cities.length > 1) ...[
          GumboxField(
            label: 'City',
            child: GumboxDropdown<String>(
              value: _cityName,
              items: widget.store.cities
                  .map((c) => DropdownMenuItem(value: c.name, child: Text(c.name)))
                  .toList(),
              onChanged: (v) {
                if (v == null || v == _cityName) return;
                final nextAreas = widget.store.areasForCity(v);
                setState(() {
                  _cityName = v;
                  _areaId = nextAreas.isNotEmpty ? nextAreas.first.id : _areaId;
                  _selectedSlot = null;
                  _clearQuote();
                });
                widget.store.setCity(v);
                _loadLiveSlots();
              },
            ),
          ),
          const SizedBox(height: 12),
        ],
        GumboxField(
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
                  _clearQuote();
                });
                _loadLiveSlots();
              }
            },
          ),
        ),
        if (widget.existing == null) ...[
          const SizedBox(height: 12),
          GumboxField(
            label: 'Service tier',
            child: GumboxSegmentedControl<String>(
              value: _tier,
              options: const [
                ('REGULAR', 'Regular'),
                ('PREMIUM', 'Premium'),
              ],
              onChanged: (v) {
                setState(() {
                  _tier = v;
                  _selectedSlot = null;
                  _clearQuote();
                });
                _loadLiveSlots();
              },
            ),
          ),
        ],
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
                          _clearQuote();
                        });
                        _loadLiveSlots();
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
                                    '${GumboxCopy.formatTime12Ist(m.slotStart)} IST',
                                  ),
                                ))
                            .toList(),
                    onChanged: (dt) {
                      if (dt == null) return;
                      setState(() {
                        _selectedSlot = matches
                            .where((m) => m.slotStart == dt)
                            .firstOrNull;
                        _clearQuote();
                      });
                    },
                  ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: GumboxButton(
            label: _checkingLive ? 'Checking slots…' : 'Check live availability',
            variant: GumboxButtonVariant.secondary,
            compact: true,
            onPressed: _checkingLive ? null : _loadLiveSlots,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          decoration: BoxDecoration(
            color: GumboxColors.visitSummaryBg,
            borderRadius: BorderRadius.circular(9),
          ),
          child: chosen != null
              ? Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${chosen.vendorName}'
                        '${chosen.vendorAvgRating != null ? ' · ★ ${chosen.vendorAvgRating!.toStringAsFixed(1)} (${chosen.vendorReviewCount})' : ''}'
                        ' · ${GumboxCopy.formatTime12Ist(chosen.slotStart)} IST · ${_service.durationMinutes} min (+${_service.bufferMinutes}m buffer)',
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: GumboxColors.ink,
                        ),
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () => showVendorPublicProfileSheet(
                        context,
                        store: widget.store,
                        vendorId: chosen.vendorId,
                        fallbackName: chosen.vendorName,
                      ),
                      child: const Text(
                        'Profile',
                        style: TextStyle(
                          color: GumboxColors.leaf,
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                )
              : Text(
                  _mode == 'NOW'
                      ? 'No immediate visits available. Choose Book for later.'
                      : 'No available visits on this date. Try another day or area.',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: GumboxColors.ink,
                  ),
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
        if (_quote != null && widget.existing == null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: GumboxColors.soft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _quote!.isExpired
                    ? GumboxColors.dangerBorder
                    : GumboxColors.leaf,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Quote review',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                        color: GumboxColors.leaf,
                      ),
                    ),
                    GumboxPill(
                      _quote!.isExpired
                          ? 'Expired'
                          : 'Expires in ${_quote!.secondsRemaining}s',
                      tone: _quote!.isExpired
                          ? GumboxPillTone.red
                          : GumboxPillTone.normal,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                GumboxKeyValueList(
                  rows: [
                    (
                      'Vendor',
                      '${_quote!.vendorName}'
                          '${_quote!.vendorAvgRating != null ? ' · ★ ${_quote!.vendorAvgRating!.toStringAsFixed(1)} (${_quote!.vendorReviewCount})' : ' · New'}',
                    ),
                    ('Visit time', GumboxCopy.formatDateTimeIst(_quote!.slotStart)),
                    ('Payee', _quote!.payeeLabel),
                    ('Base price', GumboxCopy.formatRupee(_quote!.baseInr)),
                    if (_quote!.discountInr > 0)
                      (
                        'Gumbox Plus discount',
                        '-${GumboxCopy.formatRupee(_quote!.discountInr)}',
                      ),
                    ('Total', GumboxCopy.formatRupee(_quote!.totalInr)),
                  ],
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => showVendorPublicProfileSheet(
                      context,
                      store: widget.store,
                      vendorId: _quote!.vendorId,
                      fallbackName: _quote!.vendorName,
                    ),
                    icon: const Icon(
                      Icons.storefront_outlined,
                      size: 16,
                      color: GumboxColors.leaf,
                    ),
                    label: const Text(
                      'View vendor profile & reviews',
                      style: TextStyle(
                        color: GumboxColors.leaf,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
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
              _quote != null
                  ? GumboxCopy.formatRupee(_quote!.totalInr)
                  : (price == null ? '—' : GumboxCopy.formatRupee(price)),
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (widget.existing == null && (_quote == null || _quote!.isExpired))
          GumboxButton(
            label: _quote?.isExpired == true ? 'Refresh quote' : 'Review quote',
            fullWidth: true,
            isLoading: widget.store.isLoading,
            onPressed: chosen == null ? null : () => _fetchQuote(chosen),
          )
        else
          GumboxButton(
            label: widget.existing != null
                ? 'Save new visit time'
                : 'Confirm booking',
            fullWidth: true,
            isLoading: widget.store.isLoading,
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
                    final created = await widget.store.confirmBookingWithQuote(
                      quote: _quote!,
                      areaId: _areaId,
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

/// Booking details bottom sheet for both Customer and Vendor apps.
