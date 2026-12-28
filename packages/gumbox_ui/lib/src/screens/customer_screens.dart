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

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final categories = store.activeCategories;
    final filtered = store.filteredServices;
    final shown = filtered.take(store.serviceLimit).toList();
    final cityNames = store.cities.map((c) => c.name).toList();
    final resultsTitle = store.searchQuery.trim().isNotEmpty
        ? 'Search results'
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
          children: [
            const Expanded(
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
              child: TextField(
                controller: _searchCtrl,
                onChanged: store.setSearchQuery,
                decoration: const InputDecoration(
                  hintText: 'Search services',
                  prefixIcon: Icon(Icons.search, size: 18, color: GumboxColors.muted),
                ),
              ),
            ),
          ],
        ),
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
                store.showAllServices();
              },
              style: TextButton.styleFrom(
                foregroundColor: GumboxColors.leaf,
                textStyle: const TextStyle(fontWeight: FontWeight.w700),
              ),
              child: const Text('See all'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (shown.isEmpty)
          const GumboxEmpty('No services match your search.')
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
          if (filtered.length > store.serviceLimit)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: GumboxButton(
                  label: 'Show more services',
                  variant: GumboxButtonVariant.secondary,
                  onPressed: store.loadMoreServices,
                ),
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
      padding: const EdgeInsets.all(12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stack = constraints.maxWidth < 390;
          final info = Row(
            children: [
              GumboxTileIcon(service.code, size: 34, iconSize: 18),
              const SizedBox(width: 9),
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
          );

          final buttons = Wrap(
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.end,
            children: [
              if (service.allowImmediate)
                GumboxButton(
                  label: 'Book now',
                  compact: true,
                  onPressed: onBookNow,
                ),
              GumboxButton(
                label: 'Book for later',
                variant: GumboxButtonVariant.secondary,
                compact: true,
                onPressed: onBookLater,
              ),
            ],
          );

          if (stack) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                info,
                const SizedBox(height: 8),
                Align(alignment: Alignment.centerRight, child: buttons),
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: info),
              const SizedBox(width: 8),
              buttons,
            ],
          );
        },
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
        Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(
            width: 220,
            child: GumboxField(
              label: 'Show bookings',
              child: GumboxDropdown<String>(
                value: store.bookingStatusFilter,
                items: const [
                  DropdownMenuItem(value: 'active', child: Text('Upcoming & active')),
                  DropdownMenuItem(value: 'past', child: Text('Past visits')),
                  DropdownMenuItem(value: 'all', child: Text('All bookings')),
                ],
                onChanged: (v) {
                  if (v != null) store.setBookingStatusFilter(v);
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (shown.isEmpty)
          const GumboxEmpty('No bookings in this view.')
        else ...[
          for (final b in shown) ...[
            GumboxBookingCard(
              booking: b,
              isVendor: false,
              onViewDetails: () =>
                  showBookingDetailSheet(context, store: store, booking: b),
              onPayNow: () =>
                  showBookingCheckoutSheet(context, store: store, booking: b),
            ),
            const SizedBox(height: 8),
          ],
          if (filtered.length > store.bookingLimit)
            Align(
              alignment: Alignment.centerLeft,
              child: GumboxButton(
                label: 'Show more bookings',
                variant: GumboxButtonVariant.secondary,
                onPressed: store.loadMoreBookings,
              ),
            ),
        ],
      ],
    );
  }
}

