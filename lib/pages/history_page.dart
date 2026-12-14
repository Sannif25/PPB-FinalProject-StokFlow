import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/stock_provider.dart';
import '../theme.dart';
import '../widgets/widgets.dart';

/// Riwayat transaksi (sliver). Filter jenis, barang, dan rentang tanggal.
class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Data dan state filter diambil dari StockProvider, jadi filter tetap ada saat pindah tab.
    final p = context.watch<StockProvider>();
    final hasFilter = p.historyType != null || p.historyItem != null || p.historyRange != null;

    return SliverMainAxisGroup(slivers: [
      // Panel filter: jenis transaksi (chip), barang (dropdown), dan rentang tanggal.
      SliverToBoxAdapter(
        child: Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              height: 38,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(label: const Text('Semua'), selected: p.historyType == null, onSelected: (_) => p.setHistoryType(null)),
                ),
                for (final t in TxType.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(label: Text(t.label), selected: p.historyType == t, onSelected: (_) => p.setHistoryType(t)),
                  ),
              ]),
            ),
            const SizedBox(height: 9),
            DropdownButtonFormField<int?>(
              key: ValueKey('hi${p.historyItem}'),
              initialValue: p.historyItem,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Barang'),
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('Semua barang')),
                for (final i in p.allItems) DropdownMenuItem<int?>(value: i.id, child: Text(i.name, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: p.setHistoryItem,
            ),
            const SizedBox(height: 9),
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.date_range, size: 18),
                label: Text(p.historyRange == null ? 'Rentang tanggal' : rangeLabel(p.historyRange!.start, p.historyRange!.end)),
                onPressed: () async {
                  final r = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now().add(const Duration(days: 1)),
                    initialDateRange: p.historyRange,
                  );
                  if (r != null) p.setHistoryRange(r);
                },
              ),
              // Tombol reset hanya muncul jika ada filter aktif.
              if (hasFilter)
                TextButton.icon(
                  onPressed: p.clearHistoryFilters,
                  icon: const Icon(Icons.filter_alt_off, size: 18),
                  label: const Text('Hapus filter'),
                ),
            ]),
          ]),
        ),
      ),
      const SliverToBoxAdapter(child: SizedBox(height: 12)),
      // Daftar transaksi; p.history sudah terfilter dari provider, jadi tidak difilter lagi di sini.
      DecoratedSliver(
        decoration: BoxDecoration(color: surface, border: Border.all(color: border), borderRadius: BorderRadius.circular(13)),
        sliver: SliverPadding(
          padding: const EdgeInsets.all(13),
          sliver: SliverMainAxisGroup(slivers: [
            if (p.history.isEmpty)
              const SliverToBoxAdapter(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('Tidak ada transaksi. Coba ubah filter.', textAlign: TextAlign.center, style: TextStyle(color: muted)),
                  ),
                ),
              ),
            SliverList.builder(
              itemCount: p.history.length,
              itemBuilder: (_, i) => HistoryTile(p.history[i], full: true),
            ),
            SliverToBoxAdapter(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Divider(color: border),
                Text('Menampilkan ${fmt(p.history.length)} transaksi', style: const TextStyle(color: muted, fontSize: 11)),
              ]),
            ),
          ]),
        ),
      ),
    ]);
  }
}