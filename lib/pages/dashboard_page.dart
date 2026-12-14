import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/stock_provider.dart';
import '../theme.dart';
import '../widgets/charts.dart';
import '../widgets/widgets.dart';
import 'home_shell.dart';
import 'item_sheet.dart';

/// Konten dashboard (sliver). Header halaman dirender oleh [HomeShell].
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key, required this.go, required this.onRecord});
  final GoTo go;
  final VoidCallback onRecord;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<StockProvider>();
    final all = p.allItems;
    final attention = [...p.lowStockItems]..sort((a, b) => a.totalQty.compareTo(b.totalQty));
    final empty = all.where((i) => i.totalQty == 0).length;
    final low = attention.length - empty;
    final safe = all.length - attention.length;

    return SliverToBoxAdapter(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
            PopupMenuButton<int>(
              initialValue: p.flowPeriod,
              onSelected: p.setFlowPeriod,
              itemBuilder: (_) => [
                for (var i = 0; i < StockProvider.flowPeriodNames.length; i++)
                  PopupMenuItem(value: i, child: Text(StockProvider.flowPeriodNames[i])),
              ],
              child: DecoratedBox(
                decoration: BoxDecoration(color: surface, border: Border.all(color: border), borderRadius: BorderRadius.circular(8)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 10),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.calendar_today_outlined, size: 15, color: muted),
                    const SizedBox(width: 7),
                    Text(p.flow.rangeText, style: const TextStyle(fontSize: 12)),
                    const SizedBox(width: 4),
                    const Icon(Icons.expand_more, size: 16, color: muted),
                  ]),
                ),
              ),
            ),
            FilledButton.icon(onPressed: onRecord, icon: const Icon(Icons.add, size: 18), label: const Text('Catat stok')),
          ]),
        ),
        const SizedBox(height: 13),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Metric('Total SKU', all.length, 'SKU dalam inventaris', Icons.inventory_2_outlined, accent)),
          const SizedBox(width: 9),
          Expanded(child: Metric('Total Unit Stok', p.stats.totalQty, 'Tersebar di ${p.locations.length} lokasi', Icons.layers_outlined, blue)),
        ]),
        const SizedBox(height: 9),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Metric('Stok Rendah', low, 'Mendekati batas minimum', Icons.warning_amber_rounded, gold)),
          const SizedBox(width: 9),
          Expanded(child: Metric('Stok Habis', empty, 'Perlu pengadaan ulang', Icons.inventory_2_outlined, rose)),
        ]),
        const SizedBox(height: 12),
        ActivityChart(data: p.flow),
        const SizedBox(height: 12),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SectionTitle('Kondisi Stok', 'Distribusi stok per SKU', action: ToneIcon(Icons.layers_outlined, muted)),
            const SizedBox(height: 8),
            Row(children: [
              SizedBox(
                width: 104,
                height: 104,
                child: Stack(alignment: Alignment.center, children: [
                  Positioned.fill(child: CustomPaint(painter: DonutPainter(safe, low, empty))),
                  Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(fmt(all.length), style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800, height: 1.1)),
                    const Text('Total SKU', style: TextStyle(fontSize: 10, color: muted)),
                  ]),
                ]),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(children: [
                  Legend('Stok aman', accent, count: safe),
                  const SizedBox(height: 8),
                  Legend('Stok rendah', gold, count: low),
                  const SizedBox(height: 8),
                  Legend('Stok habis', slate, count: empty),
                ]),
              ),
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SectionTitle(
              'Aktivitas Terbaru',
              'Transaksi yang baru dicatat',
              action: TextButton(onPressed: () => go(StockPage.history), child: const Text('Lihat riwayat', style: TextStyle(fontSize: 11))),
            ),
            const SizedBox(height: 6),
            if (p.recent.isEmpty)
              const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Text('Belum ada transaksi.', style: TextStyle(color: muted, fontSize: 12))),
            for (final e in p.recent.take(4)) HistoryTile(e),
          ]),
        ),
        const SizedBox(height: 12),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SectionTitle('Perlu Perhatian', 'Barang yang perlu diisi ulang', action: StatusPill(fmt(attention.length), gold)),
            const SizedBox(height: 6),
            if (attention.isEmpty) const Text('Semua barang memiliki stok aman.', style: TextStyle(color: muted, fontSize: 12)),
            for (final item in attention.take(3))
              ItemTile(
                item,
                onTap: () => showItemSheet(context, item, go),
                trailing: Text('${fmt(item.totalQty)} ${item.unit}',
                    style: TextStyle(fontSize: 11, color: healthOf(item.totalQty, item.minimumStock).tone, fontWeight: FontWeight.w700)),
              ),
            TextButton(onPressed: () => go(StockPage.items, attention: true), child: const Text('Lihat barang →')),
          ]),
        ),
      ]),
    );
  }
}
