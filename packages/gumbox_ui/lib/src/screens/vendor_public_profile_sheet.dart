part of 'booking_sheets.dart';

/// Public vendor profile & reviews bottom sheet for customers.
void showVendorPublicProfileSheet(
  BuildContext context, {
  required GumboxStore store,
  required String vendorId,
  String? fallbackName,
}) {
  showGumboxSheet<void>(
    context,
    title: fallbackName ?? 'Vendor profile',
    builder: (ctx) => _VendorPublicProfileBody(
      store: store,
      vendorId: vendorId,
    ),
  );
}

class _VendorPublicProfileBody extends StatefulWidget {
  const _VendorPublicProfileBody({
    required this.store,
    required this.vendorId,
  });

  final GumboxStore store;
  final String vendorId;

  @override
  State<_VendorPublicProfileBody> createState() =>
      _VendorPublicProfileBodyState();
}

class _VendorPublicProfileBodyState extends State<_VendorPublicProfileBody> {
  VendorPublicProfile? _profile;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await widget.store.fetchVendorPublicProfile(widget.vendorId);
    if (!mounted) return;
    setState(() {
      _profile = res;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 28),
        child: Center(
          child: CircularProgressIndicator(color: GumboxColors.leaf),
        ),
      );
    }
    final p = _profile;
    if (p == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Could not load this vendor profile right now.',
            style: TextStyle(color: GumboxColors.muted),
          ),
          const SizedBox(height: 12),
          GumboxButton(
            label: 'Retry',
            variant: GumboxButtonVariant.secondary,
            onPressed: () {
              setState(() => _loading = true);
              _load();
            },
          ),
        ],
      );
    }

    final ratingLabel =
        p.avgRating == null ? 'New' : p.avgRating!.toStringAsFixed(1);
    final reviewWord = p.reviewCount == 1 ? 'review' : 'reviews';
    final jobWord = p.completedJobs == 1 ? 'job' : 'jobs';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header summary card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: GumboxColors.soft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: GumboxColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.businessName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${p.displayType} · ${p.areaLabel.isNotEmpty ? p.areaLabel : p.cityName}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: GumboxColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GumboxPill(
                    p.isOnline ? 'Online' : 'Offline',
                    tone: p.isOnline
                        ? GumboxPillTone.normal
                        : GumboxPillTone.warm,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: GumboxColors.leaf,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: 16,
                          color: GumboxColors.lime,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          ratingLabel,
                          style: const TextStyle(
                            color: GumboxColors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 14.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      p.reviewCount == 0
                          ? '${p.completedJobs} $jobWord completed · No reviews yet'
                          : '${p.reviewCount} $reviewWord · ${p.completedJobs} $jobWord completed',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: GumboxColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
              if (p.reviewCount > 0) ...[
                const SizedBox(height: 12),
                for (var s = 5; s >= 1; s--) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 24,
                          child: Text(
                            '$s★',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: GumboxColors.muted,
                            ),
                          ),
                        ),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: (p.ratingBreakdown[s] ?? 0) /
                                  p.reviewCount,
                              minHeight: 6,
                              backgroundColor: GumboxColors.line,
                              color: GumboxColors.leaf,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 20,
                          child: Text(
                            '${p.ratingBreakdown[s] ?? 0}',
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              fontSize: 12,
                              color: GumboxColors.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        GumboxKeyValueList(
          rows: [
            ('Experience', '${p.experienceYears} years'),
            if (p.vendorType.toUpperCase() == 'AGENCY')
              ('Team size', '${p.teamSize} members'),
            if (p.languages.isNotEmpty) ('Languages', p.languages),
            if (p.description.isNotEmpty) ('About', p.description),
          ],
        ),
        if (p.services.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text(
            'Services offered',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: p.services
                .map((s) => GumboxPill(s))
                .toList(),
          ),
        ],
        const SizedBox(height: 16),
        Text(
          'Customer reviews (${p.reviewCount})',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        const SizedBox(height: 8),
        if (p.reviews.isEmpty)
          const GumboxEmpty(
            'Reviews will appear here after customers rate completed visits.',
            icon: 'star',
            title: 'No reviews yet',
          )
        else
          for (final r in p.reviews) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: GumboxColors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: GumboxColors.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${r.customerName} · ${r.serviceName}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(
                          5,
                          (i) => Icon(
                            i < r.score
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            size: 15,
                            color: i < r.score
                                ? GumboxColors.leaf
                                : GumboxColors.line,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (r.comment.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      r.comment,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: GumboxColors.ink,
                        height: 1.4,
                      ),
                    ),
                  ],
                  if (r.createdAt != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      GumboxCopy.formatDate(r.createdAt!),
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: GumboxColors.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
      ],
    );
  }
}
