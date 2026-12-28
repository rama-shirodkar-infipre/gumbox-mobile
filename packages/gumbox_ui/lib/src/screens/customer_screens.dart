import 'package:flutter/material.dart';
import '../copy.dart';
import '../icons.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'booking_sheets.dart';


part 'customer_account_screens.dart';

class CustomerExploreScreen extends StatefulWidget {
  const CustomerExploreScreen({super.key, required this.store});

  final GumboxStore store;

  @override
  State<CustomerExploreScreen> createState() => _CustomerExploreScreenState();
}

class _CustomerExploreScreenState extends State<CustomerExploreScreen> {
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final categories = store.activeCategories;
    final filtered = store.filteredServices;
    final isSearching = store.searchQuery.trim().isNotEmpty;
    final shown = isSearching
        ? filtered
        : filtered.take(store.serviceLimit).toList();
    final cityNames = store.cities.map((c) => c.name).toList();
    final resultsTitle = isSearching
        ? 'Search results (${filtered.length})'
        : (store.selectedCategory == 'all'
            ? 'Popular in ${store.selectedCityName}'
            : store.selectedCategory);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // City switcher row matching `.city-row`
        Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: Row(
            children: [
              const GumboxIcon('pin', size: 20, color: GumboxColors.leaf),
              const SizedBox(width: 8),
              SizedBox(
                width: 165,
                child: GumboxDropdown<String>(
                  value: cityNames.contains(store.selectedCityName)
                      ? store.selectedCityName
                      : cityNames.firstOrNull,
                  items: cityNames
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) store.setCity(v);
                  },
                ),
              ),
            ],
          ),
        ),
        // Hero card matching `.phone-frame .customer-hero`
        GumboxHeroCard(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'HOME SERVICES · ${store.selectedCityName.toUpperCase()}',
                style: const TextStyle(
                  color: GumboxColors.limeSoft,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'What needs fixing?',
                style: TextStyle(
                  color: GumboxColors.white,
                  fontSize: 32,
                  height: 1.0,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.5,
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                'Book the next available visit or pick a time that suits you.',
                style: TextStyle(
                  color: GumboxColors.heroText,
                  fontSize: 14.5,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // Services title + search input
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Expanded(
              flex: 2,
              child: Text(
                'Services',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 3,
              child: TextField(
                controller: _searchCtrl,
                focusNode: _searchFocus,
                textInputAction: TextInputAction.search,
                onSubmitted: (v) {
                  _searchFocus.unfocus();
                  store.setSearchQuery(v);
                },
                onChanged: (v) {
                  setState(() {});
                  store.setSearchQuery(v);
                },
                decoration: InputDecoration(
                  hintText: 'Search services',
                  prefixIcon: IconButton(
                    tooltip: 'Search services',
                    icon: const Icon(
                      Icons.search,
                      size: 18,
                      color: GumboxColors.leaf,
                    ),
                    onPressed: () {
                      if (_searchCtrl.text.trim().isEmpty) {
                        _searchFocus.requestFocus();
                      } else {
                        _searchFocus.unfocus();
                        store.setSearchQuery(_searchCtrl.text);
                      }
                    },
                  ),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(
                            Icons.close,
                            size: 18,
                            color: GumboxColors.muted,
                          ),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() {});
                            store.setSearchQuery('');
                          },
                        )
                      : null,
                ),
              ),
            ),
          ],
        ),
        if (!isSearching) ...[
          const SizedBox(height: 10),
          // 4-column category grid matching `.categories`
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 7,
            mainAxisSpacing: 7,
            childAspectRatio: 0.96,
            children: [
              for (final item in categories)
                _CategoryTile(
                  item: item,
                  selected: store.selectedCategory == item.category,
                  onTap: () => store.setCategory(item.category),
                ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              resultsTitle,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
              ),
            ),
            TextButton(
              onPressed: () {
                _searchCtrl.clear();
                _searchFocus.unfocus();
                setState(() {});
                store.showAllServices();
              },
              style: TextButton.styleFrom(
                foregroundColor: GumboxColors.leaf,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                textStyle: const TextStyle(fontWeight: FontWeight.w700),
              ),
              child: const Text('See all'),
            ),
          ],
        ),
        if (store.selectedCategory != 'all') ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: ActionChip(
              avatar: const Icon(Icons.close, size: 14, color: GumboxColors.leaf),
              label: Text(
                'Clear: ${store.selectedCategory}',
                style: const TextStyle(
                  color: GumboxColors.leaf,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              backgroundColor: GumboxColors.pillBg,
              side: BorderSide.none,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(99),
              ),
              onPressed: () => store.showAllServices(),
            ),
          ),
        ],
        const SizedBox(height: 6),
        if (!store.catalogueLoaded && store.isLoading)
          const GumboxSkeletonList(count: 3, height: 74)
        else if (shown.isEmpty)
          GumboxEmpty(
            'Try another search term or pull down to refresh from the server.',
            icon: 'grid',
            title: 'No matching services',
            action: store.selectedCategory != 'all' ||
                    store.searchQuery.isNotEmpty
                ? GumboxButton(
                    label: 'Show all services',
                    variant: GumboxButtonVariant.secondary,
                    compact: true,
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() {});
                      store.showAllServices();
                    },
                  )
                : null,
          )
        else ...[
          for (final s in shown) ...[
            _ServiceRowCard(
              service: s,
              cityName: store.selectedCityName,
              onBookNow: () => showBookingFormSheet(
                context,
                store: store,
                service: s,
                initialMode: 'NOW',
              ),
              onBookLater: () => showBookingFormSheet(
                context,
                store: store,
                service: s,
                initialMode: 'LATER',
              ),
            ),
            const SizedBox(height: 7),
          ],
          if (shown.length < filtered.length)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: GumboxButton(
                label: 'Show more services',
                variant: GumboxButtonVariant.secondary,
                fullWidth: true,
                onPressed: store.loadMoreServices,
              ),
            ),
        ],
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final ServiceItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? GumboxColors.categoryPressedBg : GumboxColors.white,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: selected
                  ? GumboxColors.categoryPressedBorder
                  : GumboxColors.line,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GumboxTileIcon(item.code, size: 32, iconSize: 18),
              const SizedBox(height: 5),
              Text(
                item.category,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                  color: GumboxColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ServiceRowCard extends StatelessWidget {
  const _ServiceRowCard({
    required this.service,
    required this.cityName,
    required this.onBookNow,
    required this.onBookLater,
  });

  final ServiceItem service;
  final String cityName;
  final VoidCallback onBookNow;
  final VoidCallback onBookLater;

  @override
  Widget build(BuildContext context) {
    final regularRate = service.ratesFor(cityName)?.$1;
    return GumboxPanel(
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              GumboxTileIcon(service.code, size: 38, iconSize: 19),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      service.name,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text.rich(
                      TextSpan(
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: GumboxColors.muted,
                        ),
                        children: [
                          TextSpan(text: '${service.durationMinutes} min'),
                          if (regularRate != null) ...[
                            const TextSpan(text: ' · From '),
                            TextSpan(
                              text: GumboxCopy.formatRupee(regularRate),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: GumboxColors.ink,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              if (service.allowImmediate) ...[
                Expanded(
                  child: GumboxButton(
                    label: 'Book now',
                    compact: true,
                    fullWidth: true,
                    onPressed: onBookNow,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: GumboxButton(
                  label: 'Book for later',
                  variant: GumboxButtonVariant.secondary,
                  compact: true,
                  fullWidth: true,
                  onPressed: onBookLater,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class CustomerBookingsScreen extends StatelessWidget {
  const CustomerBookingsScreen({super.key, required this.store});

  final GumboxStore store;

  @override
  Widget build(BuildContext context) {
    final filtered = store.filterBookings(store.customerBookings);
    final shown = filtered.take(store.bookingLimit).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const GumboxPageTitle(
          eyebrow: 'Customer app',
          title: 'My bookings',
          subtitle: 'Track confirmed visits and payments.',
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
          GumboxEmpty(
            'Confirmed visits and past bookings will appear here.',
            icon: 'jobs',
            title: 'No bookings in this view',
            action: GumboxButton(
              label: 'Browse services',
              variant: GumboxButtonVariant.secondary,
              compact: true,
              onPressed: () => store.setTab(0),
            ),
          )
        else ...[
          for (final b in shown) ...[
            GumboxBookingCard(
              booking: b,
              isVendor: false,
              onViewDetails: () =>
                  showBookingDetailSheet(context, store: store, booking: b),
              onPayNow: () =>
                  showBookingCheckoutSheet(context, store: store, booking: b),
              onReviewExtra: () =>
                  showExtraChargeReviewSheet(context, store: store, booking: b),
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

