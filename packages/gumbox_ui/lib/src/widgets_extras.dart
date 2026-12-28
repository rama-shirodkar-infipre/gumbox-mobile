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
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: GumboxColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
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
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 14, 10),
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
                    width: 44,
                    height: 44,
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
                              'Ã—',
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
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                child: builder(sheetCtx),
              ),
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

void showResetDemoSheet(BuildContext context, VoidCallback onConfirm) {
  showGumboxSheet<void>(
    context,
    title: 'Reset demo?',
    builder: (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'This clears changes made to the prototype in this session.',
          style: TextStyle(color: GumboxColors.muted, fontSize: 14.5),
        ),
        const SizedBox(height: 16),
        GumboxButton(
          label: 'Reset sample data',
          onPressed: () {
            Navigator.of(ctx).pop();
            onConfirm();
          },
        ),
      ],
    ),
  );
}

void showNotificationsSheet(
  BuildContext context, {
  required List<dynamic> items,
  required ValueChanged<dynamic> onMarkRead,
}) {
  showGumboxSheet<void>(
    context,
    title: 'Notifications',
    builder: (_) {
      if (items.isEmpty) {
        return const GumboxEmpty('No notifications yet.');
      }
      return Column(
        children: [
          for (final item in items)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: GumboxColors.line)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                      onPressed: () => onMarkRead(item),
                      child: const Text('Mark read'),
                    ),
                ],
              ),
            ),
        ],
      );
    },
  );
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
