part of 'widgets.dart';

class GumboxTimeline extends StatelessWidget {
  const GumboxTimeline({super.key, required this.entries});

  final List<String> entries;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < entries.length; i++)
          Container(
            margin: const EdgeInsets.only(left: 5),
            padding: EdgeInsets.fromLTRB(13, 0, 0, i == entries.length - 1 ? 2 : 12),
            decoration: const BoxDecoration(
              border: Border(
                left: BorderSide(color: GumboxColors.timelineLine, width: 2),
              ),
            ),
            child: Text(
              entries[i],
              style: const TextStyle(fontSize: 13.5, color: GumboxColors.ink),
            ),
          ),
      ],
    );
  }
}

class GumboxAccordion extends StatefulWidget {
  const GumboxAccordion({
    super.key,
    required this.title,
    required this.child,
    this.initiallyExpanded = false,
  });

  final String title;
  final Widget child;
  final bool initiallyExpanded;

  @override
  State<GumboxAccordion> createState() => _GumboxAccordionState();
}

class _GumboxAccordionState extends State<GumboxAccordion> {
  late bool expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => setState(() => expanded = !expanded),
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Icon(
                  expanded ? Icons.arrow_drop_down : Icons.arrow_right,
                  color: GumboxColors.leaf,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    widget.title,
                    style: const TextStyle(
                      color: GumboxColors.leaf,
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (expanded) ...[
          const SizedBox(height: 6),
          widget.child,
        ],
      ],
    );
  }
}

class GumboxDataTable extends StatelessWidget {
  const GumboxDataTable({
    super.key,
    required this.headers,
    required this.rows,
  });

  final List<String> headers;
  final List<List<Widget>> rows;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Table(
        defaultColumnWidth: const IntrinsicColumnWidth(),
        border: const TableBorder(
          horizontalInside: BorderSide(color: GumboxColors.line),
        ),
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          TableRow(
            decoration: const BoxDecoration(color: GumboxColors.tableHeadBg),
            children: [
              for (final h in headers)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                  child: Text(
                    h,
                    style: const TextStyle(
                      color: GumboxColors.tableHeadInk,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          for (final row in rows)
            TableRow(
              children: [
                for (final cell in row)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                    child: cell,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Mobile bottom sheet mirroring Gumbox_UI_Source `<dialog>` on mobile viewport.
Future<T?> showGumboxSheet<T>(
  BuildContext context, {
  required String title,
  required Widget Function(BuildContext sheetContext) builder,
  Widget Function(BuildContext sheetContext)? footerBuilder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: GumboxColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    constraints: BoxConstraints(
      maxWidth: 540,
      maxHeight: MediaQuery.sizeOf(context).height * 0.92,
    ),
    builder: (sheetCtx) {
      final bottomInset = MediaQuery.viewInsetsOf(sheetCtx).bottom;
      return Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: GumboxColors.dragHandle,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 14, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.7,
                        color: GumboxColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 40,
                    height: 40,
                    child: Material(
                      color: GumboxColors.helpBg,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => Navigator.of(sheetCtx).pop(),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: GumboxColors.line),
                          ),
                          child: const Center(
                            child: Text(
                              '×',
                              style: TextStyle(
                                fontSize: 22,
                                color: GumboxColors.ink,
                                height: 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                child: builder(sheetCtx),
              ),
            ),
            if (footerBuilder != null)
              Container(
                decoration: const BoxDecoration(
                  color: GumboxColors.white,
                  border: Border(top: BorderSide(color: GumboxColors.line)),
                ),
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                child: footerBuilder(sheetCtx),
              ),
          ],
        ),
      );
    },
  );
}

void showHelpSheet(BuildContext context, String message) {
  showGumboxSheet<void>(
    context,
    title: 'Page help',
    builder: (_) => Text(
      message,
      style: const TextStyle(
        fontSize: 15,
        height: 1.55,
        color: GumboxColors.ink,
      ),
    ),
  );
}

Future<void> showSignOutDialog(
  BuildContext context,
  Future<void> Function() onConfirm,
) {
  return showDialog<void>(
    context: context,
    builder: (dialogCtx) => Dialog(
      backgroundColor: GumboxColors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: GumboxColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Sign out?',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: GumboxColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Are you sure you want to sign out of your Gumbox account?',
              style: TextStyle(
                fontSize: 14.5,
                height: 1.45,
                color: GumboxColors.muted,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: GumboxButton(
                    label: 'Cancel',
                    variant: GumboxButtonVariant.secondary,
                    fullWidth: true,
                    onPressed: () => Navigator.of(dialogCtx).pop(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GumboxButton(
                    label: 'Sign out',
                    variant: GumboxButtonVariant.danger,
                    fullWidth: true,
                    onPressed: () async {
                      Navigator.of(dialogCtx).pop();
                      await onConfirm();
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

void showNotificationsSheet(
  BuildContext context, {
  required List<dynamic> items,
  required ValueChanged<dynamic> onMarkRead,
  void Function(dynamic item)? onOpen,
}) {
  bool unreadOnly = false;
  showGumboxSheet<void>(
    context,
    title: 'Notifications',
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final filtered = unreadOnly
            ? items.where((i) => i.isUnread as bool).toList()
            : items;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GumboxSegmentedControl<bool>(
              value: unreadOnly,
              options: const [
                (false, 'All'),
                (true, 'Unread'),
              ],
              onChanged: (v) => setState(() => unreadOnly = v),
            ),
            const SizedBox(height: 12),
            if (filtered.isEmpty)
              GumboxEmpty(
                unreadOnly
                    ? 'You are all caught up.'
                    : 'Notifications about your bookings and updates will appear here.',
                icon: 'jobs',
                title: unreadOnly ? 'No unread notifications' : 'No notifications yet',
              )
            else
              for (final item in filtered)
                InkWell(
                  onTap: () {
                    onMarkRead(item);
                    Navigator.of(ctx).pop();
                    onOpen?.call(item);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: GumboxColors.line)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (item.isUnread as bool)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(top: 6, right: 8),
                            decoration: const BoxDecoration(
                              color: GumboxColors.brandDot,
                              shape: BoxShape.circle,
                            ),
                          ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title as String,
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.message as String,
                                style: const TextStyle(
                                  color: GumboxColors.muted,
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (item.isUnread as bool)
                          TextButton(
                            onPressed: () {
                              onMarkRead(item);
                              setState(() {});
                            },
                            child: const Text('Mark read'),
                          ),
                      ],
                    ),
                  ),
                ),
          ],
        );
      },
    ),
  );
}

/// Retry banner shown when a network/API request fails.
class GumboxErrorBanner extends StatelessWidget {
  const GumboxErrorBanner({
    super.key,
    required this.message,
    required this.onRetry,
    this.onDismiss,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: GumboxColors.pillRedBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: GumboxColors.dangerBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: GumboxColors.pillRedInk,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          GumboxButton(
            label: 'Retry',
            variant: GumboxButtonVariant.danger,
            compact: true,
            onPressed: onRetry,
          ),
          if (onDismiss != null)
            IconButton(
              icon: const Icon(Icons.close, size: 18, color: GumboxColors.pillRedInk),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              onPressed: onDismiss,
            ),
        ],
      ),
    );
  }
}

class GumboxNoticeBanner extends StatelessWidget {
  const GumboxNoticeBanner({super.key, required this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    if (message == null || message!.isEmpty) return const SizedBox.shrink();
    return Align(
      alignment: Alignment.bottomRight,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Material(
          color: GumboxColors.noticeBg,
          elevation: 8,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 13),
            child: Text(
              message!,
              style: const TextStyle(
                color: GumboxColors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GumboxKeyValueList extends StatelessWidget {
  const GumboxKeyValueList({super.key, required this.rows});

  final List<(String label, String value)> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final row in rows)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: GumboxColors.line)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.$1,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: GumboxColors.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  row.$2,
                  style: const TextStyle(
                    fontSize: 14.5,
                    color: GumboxColors.ink,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class GumboxDropdown<T> extends StatelessWidget {
  const GumboxDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      isExpanded: true,
      icon: const Icon(Icons.keyboard_arrow_down, color: GumboxColors.leaf),
      decoration: const InputDecoration(),
      items: items,
      onChanged: onChanged,
    );
  }
}

/// Rounded segmented pill selector matching the Gumbox aesthetic.
class GumboxSegmentedControl<T> extends StatelessWidget {
  const GumboxSegmentedControl({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final List<(T value, String label)> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: GumboxColors.soft,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: GumboxColors.line),
      ),
      child: Row(
        children: [
          for (final opt in options)
            Expanded(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onChanged(opt.$1);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                  decoration: BoxDecoration(
                    color: opt.$1 == value
                        ? GumboxColors.leaf
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    opt.$2,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: opt.$1 == value
                          ? GumboxColors.white
                          : GumboxColors.ink,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Horizontal booking status progress stepper.
class GumboxStatusStepper extends StatelessWidget {
  const GumboxStatusStepper({super.key, required this.status});

  final String status;

  static const _steps = [
    ('CONFIRMED', 'Confirmed'),
    ('EN_ROUTE', 'On the way'),
    ('IN_PROGRESS', 'In progress'),
    ('COMPLETED', 'Done'),
  ];

  @override
  Widget build(BuildContext context) {
    if (status == 'CANCELLED' || status == 'REJECTED' || status == 'NO_SHOW') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: GumboxColors.pillRedBg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          status == 'CANCELLED'
              ? 'Booking cancelled'
              : (status == 'NO_SHOW' ? 'Marked as no show' : 'Booking declined'),
          style: const TextStyle(
            color: GumboxColors.pillRedInk,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }

    final currentIdx = switch (status) {
      'CONFIRMED' => 0,
      'EN_ROUTE' => 1,
      'IN_PROGRESS' => 2,
      'COMPLETED' => 3,
      _ => -1,
    };

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < _steps.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.only(top: 10),
                color: i <= currentIdx ? GumboxColors.leaf : GumboxColors.line,
              ),
            ),
          Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: i <= currentIdx
                      ? GumboxColors.leaf
                      : GumboxColors.soft,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: i <= currentIdx
                        ? GumboxColors.leaf
                        : GumboxColors.line,
                  ),
                ),
                child: Center(
                  child: i < currentIdx || (i == 3 && currentIdx == 3)
                      ? const Icon(Icons.check, size: 13, color: GumboxColors.lime)
                      : Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: i == currentIdx
                                ? GumboxColors.lime
                                : GumboxColors.muted.withValues(alpha: 0.35),
                            shape: BoxShape.circle,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 5),
              SizedBox(
                width: 64,
                child: Text(
                  _steps[i].$2,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight:
                        i == currentIdx ? FontWeight.w800 : FontWeight.w600,
                    color: i <= currentIdx
                        ? GumboxColors.ink
                        : GumboxColors.muted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Soft animated shimmer skeleton card while API lists load.
class GumboxSkeletonList extends StatefulWidget {
  const GumboxSkeletonList({super.key, this.count = 3, this.height = 76});

  final int count;
  final double height;

  @override
  State<GumboxSkeletonList> createState() => _GumboxSkeletonListState();
}

class _GumboxSkeletonListState extends State<GumboxSkeletonList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      return Column(
        children: [
          for (var i = 0; i < widget.count; i++) ...[
            Container(
              height: widget.height,
              width: double.infinity,
              decoration: BoxDecoration(
                color: GumboxColors.shimmerBase,
                borderRadius: BorderRadius.circular(13),
              ),
            ),
            if (i < widget.count - 1) const SizedBox(height: 8),
          ],
        ],
      );
    }
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final color = Color.lerp(
          GumboxColors.shimmerBase,
          GumboxColors.shimmerHighlight,
          _ctrl.value,
        )!;
        return Column(
          children: [
            for (var i = 0; i < widget.count; i++) ...[
              Container(
                height: widget.height,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
              if (i < widget.count - 1) const SizedBox(height: 8),
            ],
          ],
        );
      },
    );
  }
}
