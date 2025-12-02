// lib/layout/topbar.dart
import 'dart:async';
import 'package:flutter/material.dart';
// (opsional) kalau mau default navigasi ke halaman tertentu:
import '../core/routes.dart';

typedef TopBarFilter = ({
  DateTimeRange? range,
  String? type, // 'all' | 'income' | 'expense'
});

class TopBar extends StatefulWidget {
  /// Dipanggil saat user mengetik/submit di search.
  final ValueChanged<String>? onSearch;

  /// Dipanggil saat user men-tap tombol notifikasi.
  final VoidCallback? onOpenNotifications;

  /// Dipanggil saat user men-tap tombol filter.
  final ValueChanged<TopBarFilter>? onOpenFilters;

  /// Nilai awal search (misal diisi dari state screen).
  final String initialQuery;

  const TopBar({
    super.key,
    this.onSearch,
    this.onOpenNotifications,
    this.onOpenFilters,
    this.initialQuery = '',
  });

  @override
  State<TopBar> createState() => _TopBarState();
}

class _TopBarState extends State<TopBar> {
  late final TextEditingController _search;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(text: widget.initialQuery);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _emitSearch(String q) {
    // Debounce biar gak spam
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (widget.onSearch != null) {
        widget.onSearch!(q);
      } else {
        // Default: arahkan ke halaman transaksi sambil kirim argumen query
        Navigator.of(context).pushNamed(
          AppRoutes.transactions,
          arguments: {'q': q},
        );
      }
    });
  }

  Future<void> _defaultOpenNotifications() async {
    // Jika tidak ada callback: tampilkan dialog sederhana
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Notifications'),
        content: const SizedBox(
          width: 360,
          child: Text('Belum ada notifikasi.'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
        ],
      ),
    );
  }

  Future<void> _defaultOpenFilters() async {
    // Bottom sheet filter sederhana -> kembalikan ke onOpenFilters / search
    final scheme = Theme.of(context).colorScheme;
    DateTimeRange? pickedRange;
    String type = 'all';

    final result = await showModalBottomSheet<TopBarFilter>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16, right: 16,
            top: 16,
            bottom: 16 + MediaQuery.viewInsetsOf(ctx).bottom,
          ),
          child: StatefulBuilder(
            builder: (ctx, setSheetState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 4, width: 44,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: scheme.outlineVariant, borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Row(
                    children: [
                      Text('Filter', style: Theme.of(ctx).textTheme.titleMedium),
                      const Spacer(),
                      TextButton(onPressed: () {
                        pickedRange = null;
                        type = 'all';
                        setSheetState(() {});
                      }, child: const Text('Reset')),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Jenis transaksi
                  Row(
                    children: [
                      ChoiceChip(
                        label: const Text('All'),
                        selected: type == 'all',
                        onSelected: (_) => setSheetState(() => type = 'all'),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Income'),
                        selected: type == 'income',
                        onSelected: (_) => setSheetState(() => type = 'income'),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Expense'),
                        selected: type == 'expense',
                        onSelected: (_) => setSheetState(() => type = 'expense'),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Rentang tanggal
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.date_range),
                          label: Text(
                            pickedRange == null
                                ? 'Pilih tanggal'
                                : '${_fmt(pickedRange!.start)} - ${_fmt(pickedRange!.end)}',
                            overflow: TextOverflow.ellipsis,
                          ),
                          onPressed: () async {
                            final now = DateTime.now();
                            final init = pickedRange ??
                                DateTimeRange(
                                  start: DateTime(now.year, now.month, 1),
                                  end: DateTime(now.year, now.month + 1, 0),
                                );
                            final r = await showDateRangePicker(
                              context: ctx,
                              firstDate: DateTime(now.year - 3),
                              lastDate: DateTime(now.year + 3),
                              initialDateRange: init,
                            );
                            if (r != null) {
                              setSheetState(() => pickedRange = r);
                            }
                          },
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            Navigator.pop<TopBarFilter>(ctx, (range: pickedRange, type: type));
                          },
                          child: const Text('Terapkan'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
              );
            },
          ),
        );
      },
    );

    if (!mounted) return;
    final payload = result ?? (range: pickedRange, type: type);
    if (widget.onOpenFilters != null) {
      widget.onOpenFilters!(payload);
    } else {
      // Default: jadikan filter sebagai bagian query “semu”
      final chips = <String>[];
      if (payload.type != null && payload.type != 'all') chips.add('type:${payload.type}');
      if (payload.range != null) {
        chips.add('from:${_fmt(payload.range!.start)}');
        chips.add('to:${_fmt(payload.range!.end)}');
      }
      _emitSearch([_search.text, ...chips].where((e) => e.toString().isNotEmpty).join(' '));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(bottom: BorderSide(color: scheme.outlineVariant.withOpacity(.5))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest.withOpacity(.6),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: scheme.outlineVariant.withOpacity(.6)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.search),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _search,
                      onChanged: _emitSearch,
                      onSubmitted: _emitSearch,
                      decoration: const InputDecoration.collapsed(hintText: 'Search transaction'),
                      textInputAction: TextInputAction.search,
                    ),
                  ),
                  if (_search.text.isNotEmpty)
                    IconButton(
                      tooltip: 'Clear',
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _search.clear();
                        _emitSearch('');
                        setState(() {});
                      },
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          IconButton(
            tooltip: 'Notifications',
            onPressed: widget.onOpenNotifications ?? _defaultOpenNotifications,
            icon: const Icon(Icons.notifications_outlined),
          ),
          IconButton(
            tooltip: 'Filters',
            onPressed: widget.onOpenFilters == null ? _defaultOpenFilters : () => _defaultOpenFilters(),
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
    );
  }
}

String _fmt(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
