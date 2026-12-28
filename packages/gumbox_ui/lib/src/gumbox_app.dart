import 'package:flutter/material.dart';
import 'copy.dart';
import 'screens/auth_screens.dart';
import 'screens/customer_screens.dart';
import 'screens/vendor_registration_screen.dart';
import 'screens/vendor_screens.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

class GumboxApp extends StatefulWidget {
  const GumboxApp({super.key, required this.isVendor});

  final bool isVendor;

  @override
  State<GumboxApp> createState() => _GumboxAppState();
}

class _GumboxAppState extends State<GumboxApp> {
  late final GumboxStore _store;

  @override
  void initState() {
    super.initState();
    _store = GumboxStore(isVendor: widget.isVendor);
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isVendor = widget.isVendor;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: isVendor ? 'Gumbox | Vendor app' : 'Gumbox | Customer app',
      theme: buildGumboxTheme(),
      home: ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          final showNav = _store.isAuthenticated &&
              !_store.showCustomerRegister &&
              !_store.showVendorRegister;

          return Scaffold(
            backgroundColor: GumboxColors.outerBg,
            body: Stack(
              children: [
                Positioned.fill(
                  child: Column(
                    children: [
                      SafeArea(
                        bottom: false,
                        child: GumboxTopBar(
                          roleLabel: isVendor ? 'Vendor app' : 'Customer app',
                          unreadCount: _store.isAuthenticated
                              ? _store.unreadNotificationCount
                              : 0,
                          onBrandTap: () {
                            if (_store.isAuthenticated) {
                              _store.setTab(0);
                            }
                          },
                          onNotificationsTap: _store.isAuthenticated
                              ? () => showNotificationsSheet(
                                    context,
                                    items: _store.notifications,
                                    onMarkRead: (item) =>
                                        _store.markNotificationRead(item),
                                  )
                              : null,
                          onHelpTap: () => showHelpSheet(
                            context,
                            GumboxCopy.helpCopy[_store.currentHelpKey] ??
                                GumboxCopy.helpCopy['landing']!,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Container(
                            width: double.infinity,
                            constraints: const BoxConstraints(maxWidth: 540),
                            color: GumboxColors.paper,
                            child: ListView(
                              padding: EdgeInsets.fromLTRB(
                                16,
                                15,
                                16,
                                showNav ? 28 : 24,
                              ),
                              children: [
                                _buildBody(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_store.noticeMessage != null &&
                    _store.noticeMessage!.isNotEmpty)
                  Positioned(
                    right: 14,
                    left: 14,
                    bottom: showNav ? 14 : 24,
                    child: GumboxNoticeBanner(message: _store.noticeMessage),
                  ),
              ],
            ),
            bottomNavigationBar: showNav
                ? GumboxBottomNav(
                    items: isVendor
                        ? const [
                            ('home', 'Overview'),
                            ('jobs', 'Jobs'),
                            ('clock', 'Availability'),
                            ('grid', 'More'),
                          ]
                        : const [
                            ('home', 'Explore'),
                            ('jobs', 'Bookings'),
                            ('star', 'Membership'),
                            ('people', 'Account'),
                          ],
                    selectedIndex: _store.tabIndex,
                    onSelect: _store.setTab,
                  )
                : null,
          );
        },
      ),
    );
  }

  Widget _buildBody() {
    if (_store.showCustomerRegister) {
      return CustomerRegisterScreen(store: _store);
    }
    if (_store.showVendorRegister) {
      return VendorRegistrationScreen(
        store: _store,
        existingVendor:
            _store.vendorResubmitting ? _store.activeVendor : null,
      );
    }
    if (!_store.isAuthenticated) {
      return LoginScreen(store: _store);
    }
    if (!_store.isVendor) {
      return switch (_store.tabIndex) {
        0 => CustomerExploreScreen(store: _store),
        1 => CustomerBookingsScreen(store: _store),
        2 => CustomerPlansScreen(store: _store),
        _ => CustomerAccountScreen(store: _store),
      };
    }
    if (_store.vendorSubPage != null) {
      return switch (_store.vendorSubPage) {
        'services' => VendorServicesScreen(store: _store),
        'earnings' => VendorEarningsScreen(store: _store),
        'subscriptions' => VendorSubscriptionsScreen(store: _store),
        'application' => VendorApplicationScreen(store: _store),
        _ => VendorMoreScreen(store: _store),
      };
    }
    return switch (_store.tabIndex) {
      0 => VendorOverviewScreen(store: _store),
      1 => VendorJobsScreen(store: _store),
      2 => VendorAvailabilityScreen(store: _store),
      _ => VendorMoreScreen(store: _store),
    };
  }
}
