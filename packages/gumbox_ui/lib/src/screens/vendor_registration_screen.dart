import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../copy.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

class VendorRegistrationScreen extends StatelessWidget {
  const VendorRegistrationScreen({
    super.key,
    required this.store,
    this.existingVendor,
  });

  final GumboxStore store;
  final VendorProfile? existingVendor;

  @override
  Widget build(BuildContext context) {
    final revision = existingVendor != null &&
        existingVendor!.reviewStatus == 'CHANGES_REQUESTED';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GumboxPageTitle(
          eyebrow: 'Vendor app',
          title: revision ? 'Update vendor application' : 'Vendor registration',
          subtitle:
              'Enter your business details, service coverage and verification documents.',
        ),
        GumboxPanel(
          padding: const EdgeInsets.all(14),
          child: VendorRegistrationForm(
            store: store,
            existing: existingVendor,
            isEditing: false,
            onDone: () {},
          ),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: GumboxButton(
            label: store.isAuthenticated
                ? 'Back to application'
                : 'Back to sign in',
            variant: GumboxButtonVariant.secondary,
            onPressed: store.closeVendorRegister,
          ),
        ),
      ],
    );
  }
}

void showVendorEditSheet(
  BuildContext context, {
  required GumboxStore store,
  required VendorProfile vendor,
}) {
  showGumboxSheet<void>(
    context,
    title: 'Edit vendor',
    builder: (ctx) => VendorRegistrationForm(
      store: store,
      existing: vendor,
      isEditing: true,
      onDone: () => Navigator.of(ctx).pop(),
    ),
  );
}

class VendorRegistrationForm extends StatefulWidget {
  const VendorRegistrationForm({
    super.key,
    required this.store,
    this.existing,
    required this.isEditing,
    required this.onDone,
  });

  final GumboxStore store;
  final VendorProfile? existing;
  final bool isEditing;
  final VoidCallback onDone;

  @override
  State<VendorRegistrationForm> createState() => _VendorRegistrationFormState();
}

class _VendorRegistrationFormState extends State<VendorRegistrationForm> {
  int _step = 0;
  String? _error;

  late final TextEditingController _business;
  late final TextEditingController _owner;
  late final TextEditingController _mobile;
  late final TextEditingController _email;
  late final TextEditingController _ownerPassword;
  late final TextEditingController _experience;
  late final TextEditingController _team;
  late final TextEditingController _description;
  late final TextEditingController _licence;
  late final TextEditingController _languages;
  late final TextEditingController _registration;
  late final TextEditingController _website;
  late final TextEditingController _address;
  late final TextEditingController _postcode;
  late final TextEditingController _pan;
  late final TextEditingController _gst;
  late final TextEditingController _holder;
  late final TextEditingController _bank;
  late final TextEditingController _account;
  late final TextEditingController _ifsc;

  late String _vendorType;
  late String _legalEntity;
  late String _cityName;
  late int _primaryAreaId;
  late Set<int> _coverageAreaIds;
  late Set<int> _serviceIds;
  late String _preferredTier;
  late Map<String, VendorDocumentItem> _documents;
  bool _consent = false;

  @override
  void initState() {
    super.initState();
    final v = widget.existing;
    _business = TextEditingController(text: v?.name ?? '');
    _owner = TextEditingController(text: v?.ownerName ?? '');
    _mobile = TextEditingController(text: v?.mobile ?? '');
    _email = TextEditingController(text: v?.email ?? '');
    _ownerPassword = TextEditingController();
    _experience =
        TextEditingController(text: v != null ? v.experienceYears.toString() : '');
    _team = TextEditingController(text: v != null ? v.teamSize.toString() : '');
    _description = TextEditingController(text: v?.description ?? '');
    _licence = TextEditingController(text: v?.licenceNumber ?? '');
    _languages = TextEditingController(text: v?.languages ?? 'English');
    _registration = TextEditingController(text: v?.registrationNumber ?? '');
    _website = TextEditingController(text: v?.website ?? '');
    _address = TextEditingController(text: v?.operatingAddress ?? '');
    _postcode = TextEditingController(text: v?.operatingPin ?? '');
    _pan = TextEditingController(text: v?.pan ?? '');
    _gst = TextEditingController(text: v?.gstin ?? '');
    _holder = TextEditingController(text: v?.accountHolder ?? '');
    _bank = TextEditingController(text: v?.bankName ?? '');
    _account = TextEditingController(text: v?.accountLast4 ?? '');
    _ifsc = TextEditingController(text: v?.ifsc ?? '');

    _vendorType = v?.vendorType ?? 'PROFESSIONAL';
    _legalEntity = v?.legalEntity ?? 'INDIVIDUAL';
    _cityName = v?.cityName ?? widget.store.selectedCityName;
    final cityAreas = widget.store.areasForCity(_cityName);
    _primaryAreaId =
        v?.primaryAreaId ?? (cityAreas.isNotEmpty ? cityAreas.first.id : 1);
    _coverageAreaIds = Set<int>.from(v?.coverageAreaIds ?? []);
    _serviceIds = Set<int>.from(v?.serviceIds ?? []);
    _preferredTier = v?.tier ?? 'REGULAR';
    _documents = Map<String, VendorDocumentItem>.from(v?.documents ?? {});
    _consent = widget.isEditing;
  }

  @override
  void dispose() {
    for (final c in [
      _business,
      _owner,
      _mobile,
      _email,
      _ownerPassword,
      _experience,
      _team,
      _description,
      _licence,
      _languages,
      _registration,
      _website,
      _address,
      _postcode,
      _pan,
      _gst,
      _holder,
      _bank,
      _account,
      _ifsc,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  bool _validateStep(int step) {
    setState(() => _error = null);
    if (step == 0) {
      if (_business.text.trim().isEmpty ||
          _owner.text.trim().isEmpty ||
          !RegExp(r'^[0-9]{10}$').hasMatch(_mobile.text.trim()) ||
          !_email.text.contains('@') ||
          _description.text.trim().isEmpty ||
          _languages.text.trim().isEmpty) {
        setState(() => _error =
            'Complete all required business, contact (10-digit mobile, email) and qualification fields.');
        return false;
      }
      if (_website.text.trim().isNotEmpty &&
          !RegExp(r'^https?://', caseSensitive: false)
              .hasMatch(_website.text.trim())) {
        setState(() => _error = 'Website URL must start with http:// or https://.');
        return false;
      }
    } else if (step == 1) {
      if (_address.text.trim().isEmpty ||
          !RegExp(r'^[0-9]{6}$').hasMatch(_postcode.text.trim()) ||
          !_coverageAreaIds.contains(_primaryAreaId) ||
          _serviceIds.isEmpty) {
        setState(() => _error =
            'Enter address, 6-digit PIN, include your primary area in areas served, and select at least one service category.');
        return false;
      }
    } else if (step == 2) {
      final pan = _pan.text.trim().toUpperCase();
      final ifsc = _ifsc.text.trim().toUpperCase();
      final gst = _gst.text.trim().toUpperCase();
      if (!RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$').hasMatch(pan)) {
        setState(() => _error = 'Enter a valid 10-character PAN (e.g. ABCDE1234F).');
        return false;
      }
      if (gst.isNotEmpty &&
          !RegExp(r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$')
              .hasMatch(gst)) {
        setState(() => _error = 'Enter a valid 15-character GSTIN.');
        return false;
      }
      if (_holder.text.trim().isEmpty ||
          _bank.text.trim().isEmpty ||
          !RegExp(r'^[0-9]{4}$').hasMatch(_account.text.trim()) ||
          !RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$').hasMatch(ifsc)) {
        setState(() => _error =
            'Enter account holder, bank name, 4-digit ending, and valid 11-char IFSC.');
        return false;
      }
    } else if (step == 3) {
      final required = List<String>.from(GumboxCopy.requiredBaseDocs);
      if (_vendorType == 'AGENCY' ||
          _legalEntity == 'COMPANY' ||
          _legalEntity == 'PARTNERSHIP') {
        required.add('REGISTRATION');
      }
      if (_gst.text.trim().isNotEmpty) required.add('GST');

      final missing =
          required.where((key) => !_documents.containsKey(key)).toList();
      if (missing.isNotEmpty) {
        setState(() => _error =
            'Attach required documents before submitting: ${missing.map((k) => GumboxCopy.documentTypes[k] ?? k).join(', ')}.');
        return false;
      }
    } else if (step == 4) {
      if (!_consent) {
        setState(() => _error =
            'Confirm the declaration checkbox before submitting.');
        return false;
      }
    }
    return true;
  }

  Future<void> _pickDocument(String kind) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    final bytes = file.bytes;
    if (bytes == null || bytes.isEmpty) {
      setState(() => _error = 'Could not read selected file.');
      return;
    }
    if (bytes.length > 2 * 1024 * 1024) {
      setState(() => _error = '${file.name} exceeds the 2 MB limit.');
      return;
    }
    setState(() {
      _error = null;
      _documents[kind] = VendorDocumentItem(
        kind: kind,
        fileName: file.name,
        scanStatus: 'READY',
        bytes: bytes,
      );
    });
  }

  VendorProfile _buildProfile() {
    final existing = widget.existing;
    return VendorProfile(
      id: existing?.id ??
          'partner-${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}',
      name: _business.text.trim(),
      cityName: _cityName,
      primaryAreaId: _primaryAreaId,
      coverageAreaIds: _coverageAreaIds.toList(),
      serviceIds: _serviceIds.toList(),
      tier: widget.isEditing && (existing?.isApproved ?? false)
          ? existing!.tier
          : _preferredTier,
      vendorType: widget.isEditing && (existing?.isApproved ?? false)
          ? existing!.vendorType
          : _vendorType,
      legalEntity: _legalEntity,
      ownerName: _owner.text.trim(),
      email: _email.text.trim().toLowerCase(),
      mobile: _mobile.text.trim(),
      operatingAddress: _address.text.trim(),
      operatingPin: _postcode.text.trim(),
      experienceYears: int.tryParse(_experience.text.trim()) ?? 0,
      teamSize: int.tryParse(_team.text.trim()) ?? 1,
      description: _description.text.trim(),
      languages: _languages.text.trim(),
      licenceNumber: _licence.text.trim(),
      registrationNumber: _registration.text.trim(),
      website: _website.text.trim(),
      pan: _pan.text.trim().toUpperCase(),
      gstin: _gst.text.trim().toUpperCase(),
      bankName: _bank.text.trim(),
      accountHolder: _holder.text.trim(),
      accountLast4: _account.text.trim(),
      ifsc: _ifsc.text.trim().toUpperCase(),
      reviewStatus: existing?.reviewStatus ?? 'DRAFT',
      isOnline: existing?.isOnline ?? false,
      isActive: existing?.isActive ?? true,
      subscriptionEnd: existing?.subscriptionEnd,
      schedule: existing?.schedule,
      blockedSlots: existing?.blockedSlots,
      documents: _documents,
      history: List<String>.from(existing?.history ?? []),
    );
  }

  Future<void> _submit({bool asDraft = false}) async {
    if (!asDraft) {
      for (var s = 0; s < 5; s++) {
        if (!_validateStep(s)) {
          setState(() => _step = s);
          return;
        }
      }
    }
    if (!widget.store.isAuthenticated) {
      if (_ownerPassword.text.length < 12) {
        setState(() {
          _step = 0;
          _error = 'Enter an owner password of at least 12 characters.';
        });
        return;
      }
      final registered = await widget.store.registerVendorOwner(
        displayName: _owner.text.trim(),
        email: _email.text.trim(),
        mobile: _mobile.text.trim(),
        password: _ownerPassword.text,
      );
      if (!registered) return;
    }
    final profile = _buildProfile();
    final ok = asDraft
        ? await widget.store.saveVendorDraft(profile: profile)
        : await widget.store.submitVendorRegistration(
            profile: profile,
            isEditing: widget.isEditing,
          );
    if (ok) widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final cityNames = widget.store.cities.map((c) => c.name).toList();
    final cityAreas = widget.store.areasForCity(_cityName);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const GumboxPill('Vendor profile'),
            if (!widget.isEditing && _step < 4)
              GumboxButton(
                label: 'Save draft',
                variant: GumboxButtonVariant.secondary,
                compact: true,
                onPressed: widget.store.isLoading
                    ? null
                    : () => _submit(asDraft: true),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < 5; i++) ...[
              if (i > 0) const SizedBox(width: 5),
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  height: 5,
                  decoration: BoxDecoration(
                    color: i <= _step ? GumboxColors.leaf : GumboxColors.line,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 7),
        Text(
          'Step ${_step + 1} of 5',
          style: const TextStyle(
            color: GumboxColors.leaf2,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.02, 0),
                end: Offset.zero,
              ).animate(anim),
              child: child,
            ),
          ),
          child: KeyedSubtree(
            key: ValueKey(_step),
            child: _buildStepCard(cityNames, cityAreas),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(
            _error!,
            style: const TextStyle(
              color: GumboxColors.errorInk,
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
            ),
          ),
        ],
        const SizedBox(height: 14),
        if (_step == 0)
          GumboxButton(
            label: 'Continue',
            fullWidth: true,
            onPressed: () {
              if (_validateStep(_step)) {
                setState(() => _step += 1);
              }
            },
          )
        else
          Row(
            children: [
              Expanded(
                child: GumboxButton(
                  label: 'Back',
                  variant: GumboxButtonVariant.secondary,
                  fullWidth: true,
                  onPressed: () => setState(() {
                    _error = null;
                    _step -= 1;
                  }),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GumboxButton(
                  label: _step < 4
                      ? 'Continue'
                      : (widget.isEditing
                          ? 'Save details'
                          : 'Submit for review'),
                  isLoading: _step == 4 && widget.store.isLoading,
                  fullWidth: true,
                  onPressed: _step < 4
                      ? () {
                          if (_validateStep(_step)) {
                            setState(() => _step += 1);
                          }
                        }
                      : (widget.store.isLoading ? null : _submit),
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildStepCard(List<String> cityNames, List<ServiceArea> cityAreas) {
    final (title, body) = switch (_step) {
      0 => (
          'Business and main contact',
          Column(
            children: [
              GumboxField(
                label: 'Business or trading name',
                child: TextField(controller: _business),
              ),
              const SizedBox(height: 10),
              GumboxField(
                label: 'Owner or authorised representative',
                child: TextField(controller: _owner),
              ),
              const SizedBox(height: 10),
              GumboxField(
                label: 'Mobile number',
                child: TextField(
                  controller: _mobile,
                  keyboardType: TextInputType.phone,
                ),
              ),
              const SizedBox(height: 10),
              GumboxField(
                label: 'Business email',
                child: TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                ),
              ),
              if (!widget.store.isAuthenticated) ...[
                const SizedBox(height: 10),
                GumboxField(
                  label: 'Owner password (min 12 chars)',
                  child: TextField(
                    controller: _ownerPassword,
                    obscureText: true,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              GumboxField(
                label: 'Vendor type',
                child: GumboxDropdown<String>(
                  value: _vendorType,
                  items: const [
                    DropdownMenuItem(value: 'PROFESSIONAL', child: Text('Professional')),
                    DropdownMenuItem(value: 'AGENCY', child: Text('Agency')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _vendorType = v);
                  },
                ),
              ),
              const SizedBox(height: 10),
              GumboxField(
                label: 'Legal entity',
                child: GumboxDropdown<String>(
                  value: _legalEntity,
                  items: const [
                    DropdownMenuItem(value: 'INDIVIDUAL', child: Text('Individual')),
                    DropdownMenuItem(value: 'PROPRIETORSHIP', child: Text('Proprietorship')),
                    DropdownMenuItem(value: 'PARTNERSHIP', child: Text('Partnership')),
                    DropdownMenuItem(value: 'COMPANY', child: Text('Company')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _legalEntity = v);
                  },
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: GumboxField(
                      label: 'Years of experience',
                      child: TextField(
                        controller: _experience,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GumboxField(
                      label: 'People available',
                      child: TextField(
                        controller: _team,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              GumboxField(
                label: 'Services and qualifications',
                child: TextField(controller: _description),
              ),
              const SizedBox(height: 10),
              GumboxField(
                label: 'Trade licence or certificate number',
                child: TextField(controller: _licence),
              ),
              const SizedBox(height: 10),
              GumboxField(
                label: 'Languages for customer visits',
                child: TextField(controller: _languages),
              ),
              const SizedBox(height: 10),
              GumboxField(
                label: 'Business registration number',
                child: TextField(controller: _registration),
              ),
              const SizedBox(height: 10),
              GumboxField(
                label: 'Website or business listing',
                child: TextField(controller: _website),
              ),
            ],
          ),
        ),
      1 => (
          'Address and service coverage',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GumboxField(
                label: 'Pilot city',
                child: GumboxDropdown<String>(
                  value: _cityName,
                  items: cityNames
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v == null) return;
                    final nextAreas = widget.store.areasForCity(v);
                    setState(() {
                      _cityName = v;
                      _primaryAreaId =
                          nextAreas.isNotEmpty ? nextAreas.first.id : 1;
                      _coverageAreaIds.clear();
                    });
                  },
                ),
              ),
              const SizedBox(height: 10),
              GumboxField(
                label: 'Operating address',
                child: TextField(controller: _address),
              ),
              const SizedBox(height: 10),
              GumboxField(
                label: 'Operating PIN code',
                child: TextField(
                  controller: _postcode,
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(height: 10),
              GumboxField(
                label: 'Primary service area',
                child: GumboxDropdown<int>(
                  value: _primaryAreaId,
                  items: cityAreas
                      .map((a) => DropdownMenuItem(value: a.id, child: Text(a.label)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _primaryAreaId = v);
                  },
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Areas served',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              Wrap(
                children: [
                  for (final a in cityAreas)
                    _CheckChip(
                      label: a.label,
                      checked: _coverageAreaIds.contains(a.id),
                      onChanged: (checked) => setState(() {
                        if (checked) {
                          _coverageAreaIds.add(a.id);
                        } else {
                          _coverageAreaIds.remove(a.id);
                        }
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'Service categories',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              Wrap(
                children: [
                  for (final s in widget.store.services.where((s) => s.active))
                    _CheckChip(
                      label: '${s.category} · ${s.name}',
                      checked: _serviceIds.contains(s.id),
                      onChanged: (checked) => setState(() {
                        if (checked) {
                          _serviceIds.add(s.id);
                        } else {
                          _serviceIds.remove(s.id);
                        }
                      }),
                    ),
                ],
              ),
            ],
          ),
        ),
      2 => (
          'Tax and payout details',
          Column(
            children: [
              GumboxField(label: 'PAN', child: TextField(controller: _pan)),
              const SizedBox(height: 10),
              GumboxField(
                label: 'GSTIN, if registered',
                child: TextField(controller: _gst),
              ),
              const SizedBox(height: 10),
              GumboxField(
                label: 'Account holder name',
                child: TextField(controller: _holder),
              ),
              const SizedBox(height: 10),
              GumboxField(
                label: 'Bank name',
                child: TextField(controller: _bank),
              ),
              const SizedBox(height: 10),
              GumboxField(
                label: 'Account ending (4 digits)',
                child: TextField(
                  controller: _account,
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(height: 10),
              GumboxField(
                label: 'IFSC',
                child: TextField(controller: _ifsc),
              ),
            ],
          ),
        ),
      3 => (
          'Verification documents',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final entry in GumboxCopy.documentTypes.entries) ...[
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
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
                              '${entry.value}${GumboxCopy.requiredBaseDocs.contains(entry.key) ? ' (required)' : ''}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _documents[entry.key]?.fileName ??
                                  'PDF, JPEG or PNG · up to 2 MB',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: GumboxColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      GumboxButton(
                        label: _documents.containsKey(entry.key)
                            ? 'Replace'
                            : 'Choose file',
                        variant: GumboxButtonVariant.secondary,
                        compact: true,
                        onPressed: () => _pickDocument(entry.key),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 8),
              const Text(
                'Accepted formats: PDF, JPEG or PNG (maximum 2 MB per document).',
                style: TextStyle(fontSize: 12.5, color: GumboxColors.muted),
              ),
            ],
          ),
        ),
      _ => (
          'Plan and declaration',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GumboxField(
                label: 'Preferred subscription',
                child: GumboxDropdown<String>(
                  value: _preferredTier,
                  items: const [
                    DropdownMenuItem(value: 'REGULAR', child: Text('Regular')),
                    DropdownMenuItem(value: 'PREMIUM', child: Text('Premium')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _preferredTier = v);
                  },
                ),
              ),
              const SizedBox(height: 10),
              _CheckChip(
                label:
                    'I confirm that the business and payout details provided are accurate.',
                checked: _consent,
                onChanged: (v) => setState(() => _consent = v),
              ),
            ],
          ),
        ),
    };

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: GumboxColors.line),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: GumboxColors.leaf,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 10),
          body,
        ],
      ),
    );
  }
}

class _CheckChip extends StatelessWidget {
  const _CheckChip({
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
            Flexible(
              child: Text(
                label,
                style: const TextStyle(fontSize: 13.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
