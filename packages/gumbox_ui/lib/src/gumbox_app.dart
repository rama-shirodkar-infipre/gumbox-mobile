import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'copy.dart';
import 'models.dart';
import 'screens/auth_screens.dart';
import 'screens/booking_sheets.dart';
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
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();
  final Set<String> _dismissedReviewPrompts = {};
  bool _reviewDialogOpen = false;

  @override
  void initState() {
    super.initState();
    _store = GumboxStore(isVendor: widget.isVendor);
    _store.addListener(_onStoreChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _store.restoreSession();
    });
  }

  @override
  void dispose() {
    _store.removeListener(_onStoreChanged);
    _store.dispose();
    super.dispose();
  }

  void _onStoreChanged() {
    if (!_store.isAuthenticated) {
      _dismissedReviewPrompts.clear();
      return;
    }
    if (_store.isVendor ||
        _store.isRestoringSession ||
        _store.showCustomerRegister ||
        _reviewDialogOpen) {
      return;
    }
    final pending = _store.customerBookings
        .where((b) =>
            b.status == 'COMPLETED' &&
            b.rating == null &&
            !_dismissedReviewPrompts.contains(b.id))
        .firstOrNull;
    if (pending == null) return;

    _reviewDialogOpen = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final navCtx = _navKey.currentContext;
      if (!mounted || navCtx == null) {
        _reviewDialogOpen = false;
        return;
      }
      await showPendingReviewDialog(
        navCtx,
        store: _store,
        booking: pending,
        onReviewLater: () => _dismissedReviewPrompts.add(pending.id),
        onRateNow: () => _dismissedReviewPrompts.add(pending.id),
      );
      _reviewDialogOpen = false;
    });
  }

  Future<void> _onRefresh() async {
    if (!_store.isAuthenticated) {
      await _store.loadPublicCatalogue();
      return;
    }
    if (_store.isVendor) {
      await _store.refreshVendorWorkspace();
      await _store.refreshBookings();
      await _store.refreshSubscriptions();
    } else {
      if (_store.tabIndex == 0) {
        await _store.loadPublicCatalogue();
      } else if (_store.tabIndex == 1) {
        await _store.refreshBookings();
      } else if (_store.tabIndex == 2) {
        await _store.refreshSubscriptions();
      } else {
        await _store.refreshNotifications();
      }
    }
  }

  Future<void> _openNotification(BuildContext context, dynamic item) async {
    final notif = item as NotificationItem;
    if (notif.targetType == 'BOOKING' &&
        notif.targetPublicId != null &&
        notif.targetPublicId!.isNotEmpty) {
      _store.setTab(1);
      final booking = await _store.findOrFetchBooking(notif.targetPublicId!);
      if (booking != null && context.mounted) {
        showBookingDetailSheet(context, store: _store, booking: booking);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isVendor = widget.isVendor;
    return MaterialApp(
      navigatorKey: _navKey,
      debugShowCheckedModeBanner: false,
      title: isVendor ? 'Gumbox | Vendor app' : 'Gumbox | Customer app',
      theme: buildGumboxTheme(),
      home: ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          final reduceMotion = MediaQuery.disableAnimationsOf(context);
          final showNav = _store.isAuthenticated &&
              !_store.showCustomerRegister &&
              !_store.showVendorRegister;
          final pageKey = ValueKey(
            '${_store.isRestoringSession}-${_store.isAuthenticated}-${_store.showCustomerRegister}-${_store.showVendorRegister}-${_store.tabIndex}-${_store.vendorSubPage}',
          );

          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (didPop) return;
              final consumed = _store.handleBackNavigation();
              if (!consumed) {
                SystemNavigator.pop();
              }
            },
            child: Scaffold(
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
                                      onOpen: (item) =>
                                          _openNotification(context, item),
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
                              child: RefreshIndicator(
                                color: GumboxColors.leaf,
                                backgroundColor: GumboxColors.white,
                                onRefresh: _onRefresh,
                                child: ListView(
                                  physics: const AlwaysScrollableScrollPhysics(),
                                  padding: EdgeInsets.fromLTRB(
                                    16,
                                    15,
                                    16,
                                    showNav ? 28 : 24,
                                  ),
                                  children: [
                                    if (_store.lastError != null)
                                      GumboxErrorBanner(
                                        message: _store.lastError!,
                                        onRetry: () {
                                          _store.clearError();
                                          _onRefresh();
                                        },
                                        onDismiss: _store.clearError,
                                      ),
                                    AnimatedSwitcher(
                                      duration: reduceMotion
                                          ? Duration.zero
                                          : const Duration(milliseconds: 180),
                                      switchInCurve: Curves.easeOut,
                                      transitionBuilder: (child, anim) =>
                                          reduceMotion
                                              ? child
                                              : FadeTransition(
                                                  opacity: anim,
                                                  child: SlideTransition(
                                                    position: Tween<Offset>(
                                                      begin: const Offset(0, 0.02),
                                                      end: Offset.zero,
                                                    ).animate(anim),
                                                    child: child,
                                                  ),
                                                ),
                                      child: KeyedSubtree(
                                        key: pageKey,
                                        child: _buildBody(),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedPositioned(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    right: 14,
                    left: 14,
                    bottom: (_store.noticeMessage != null &&
                            _store.noticeMessage!.isNotEmpty)
                        ? (showNav ? 14 : 24)
                        : -80,
                    child: AnimatedOpacity(
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      opacity: (_store.noticeMessage != null &&
                              _store.noticeMessage!.isNotEmpty)
                          ? 1
                          : 0,
                      child: IgnorePointer(
                        ignoring: _store.noticeMessage == null ||
                            _store.noticeMessage!.isEmpty,
                        child: GumboxNoticeBanner(message: _store.noticeMessage),
                      ),
                    ),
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
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody() {
    if (_store.isRestoringSession) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 80),
        child: Center(
          child: CircularProgressIndicator(color: GumboxColors.leaf),
        ),
      );
    }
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
