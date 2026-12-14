import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/stock_provider.dart';
import '../theme.dart';
import '../widgets/widgets.dart';
import 'dashboard_page.dart';
import 'history_page.dart';
import 'items_page.dart';
import 'stock_form_page.dart';

/// Semua halaman yang bisa ditampilkan di dalam shell.
enum StockPage {
  dashboard('Dashboard', 'Pantau stok dan aktivitas gudang dalam satu tempat.', Icons.dashboard_outlined),
  items('Item List', 'Cari barang dan cek ketersediaan stok di setiap lokasi.', Icons.inventory_2_outlined),
  history('Stock History', 'Telusuri semua transaksi yang tercatat di gudang.', Icons.history),
  stockIn('Stock In', 'Tambahkan barang yang diterima ke lokasi penyimpanan.', Icons.move_to_inbox_outlined, green, TxType.stockIn),
  stockOut('Stock Out', 'Kurangi stok sesuai jumlah barang yang keluar.', Icons.outbox_outlined, accent, TxType.stockOut),
  move('Move Stock', 'Pindahkan barang antar lokasi tanpa mengubah total stok.', Icons.swap_horiz, blue, TxType.move),
  adjust('Adjust Stock', 'Samakan stok tercatat dengan hasil hitung fisik.', Icons.tune, gold, TxType.adjust);

  const StockPage(this.label, this.description, this.icon, [this.tone = accent, this.txType]);
  final String label;
  final String description;
  final IconData icon;
  final Color tone;
  final TxType? txType;

  bool get isOperation => txType != null;
  bool get extra => this == StockPage.move || this == StockPage.adjust;
}

/// Navigasi yang bisa dipanggil halaman anak.
typedef GoTo = void Function(StockPage page, {int? itemId, bool attention});

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  StockPage _page = StockPage.dashboard;
  int? _itemId;
  bool _attention = false;

  void _go(StockPage next, {int? itemId, bool attention = false}) => setState(() {
        _page = next;
        _itemId = itemId;
        _attention = attention;
      });

  Future<void> _showOperations({bool extras = false}) async {
    final next = await showModalBottomSheet<StockPage>(
      context: context,
      useSafeArea: true,
      builder: (context) => SafeArea(
        top: false,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(extras ? 'Fitur tambahan' : 'Pilih aktivitas', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          for (final a in StockPage.values.where((e) => extras ? e.extra : (e.isOperation && !e.extra)))
            ListTile(
              leading: ToneIcon(a.icon, a.tone),
              title: Text(a.label),
              trailing: const Icon(Icons.chevron_right, color: muted),
              onTap: () => Navigator.pop(context, a),
            ),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (mounted && next != null) _go(next);
  }

  void _showNotifications(List<Item> attention) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Notifikasi stok'),
        content: Text(attention.isEmpty ? 'Semua barang memiliki stok aman.' : '${fmt(attention.length)} barang perlu diisi ulang.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup')),
          if (attention.isNotEmpty)
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _go(StockPage.items, attention: true);
              },
              child: const Text('Lihat barang'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<StockProvider>();
    if (p.loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (p.error != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Kesalahan database:\n${p.error}', textAlign: TextAlign.center, style: const TextStyle(color: rose)),
          ),
        ),
      );
    }

    final attention = p.lowStockItems;
    final eyebrow = _page == StockPage.dashboard
        ? 'RINGKASAN INVENTARIS'
        : _page.extra
            ? 'FITUR TAMBAHAN'
            : _page.isOperation
                ? 'OPERASIONAL'
                : 'INVENTARIS GUDANG';

    final Widget body = switch (_page) {
      StockPage.dashboard => DashboardPage(go: _go, onRecord: _showOperations),
      StockPage.items => ItemsPage(key: ValueKey(_attention), go: _go, attentionOnly: _attention),
      StockPage.history => const HistoryPage(),
      _ => StockFormPage(
          key: ValueKey((_page, _itemId)),
          type: _page.txType!,
          tone: _page.tone,
          icon: _page.icon,
          initialItemId: _itemId,
          onCancel: () => _go(StockPage.dashboard),
          onSaved: () => _go(StockPage.history),
        ),
    };

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 15,
        title: InkWell(
          onTap: () => _go(StockPage.dashboard),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            ToneIcon(Icons.layers_outlined, accent, filled: true),
            SizedBox(width: 8),
            Text.rich(TextSpan(text: 'Stok', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20), children: [
              TextSpan(text: 'Flow', style: TextStyle(color: accent)),
            ])),
          ]),
        ),
        actions: [
          IconButton(tooltip: 'Cari barang', onPressed: () => _go(StockPage.items), icon: const Icon(Icons.search)),
          IconButton(
            tooltip: 'Notifikasi stok',
            onPressed: () => _showNotifications(attention),
            icon: Badge(
              isLabelVisible: attention.isNotEmpty,
              smallSize: 7,
              backgroundColor: accent,
              child: const Icon(Icons.notifications_none),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: RefreshIndicator(
            onRefresh: p.refresh,
            child: CustomScrollView(
              key: ValueKey((_page, _attention)),
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(14, 21, 14, 22),
                  sliver: SliverMainAxisGroup(slivers: [
                    SliverToBoxAdapter(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('•  $eyebrow', style: const TextStyle(color: accent, letterSpacing: 1.55, fontSize: 10, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 5),
                        Text(_page.label, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, height: 1.13, letterSpacing: -1.35)),
                        const SizedBox(height: 6),
                        Text(_page.description, style: const TextStyle(color: muted, fontSize: 13)),
                        const SizedBox(height: 15),
                      ]),
                    ),
                    body,
                  ]),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(color: surface, border: Border(top: BorderSide(color: border))),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            child: Row(children: [
              _NavAction('Dashboard', StockPage.dashboard.icon, _page == StockPage.dashboard, () => _go(StockPage.dashboard)),
              _NavAction('Barang', StockPage.items.icon, _page == StockPage.items, () => _go(StockPage.items)),
              _NavAction('Catat', Icons.add, _page.isOperation && !_page.extra, _showOperations, primary: true),
              _NavAction('Riwayat', StockPage.history.icon, _page == StockPage.history, () => _go(StockPage.history)),
              _NavAction('Lainnya', Icons.more_horiz, _page.extra, () => _showOperations(extras: true)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _NavAction extends StatelessWidget {
  const _NavAction(this.label, this.icon, this.active, this.onTap, {this.primary = false});
  final String label;
  final IconData icon;
  final bool active, primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Semantics(
          selected: active,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 54,
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (primary) ToneIcon(icon, accent, filled: true) else Icon(icon, size: 21, color: active ? accent : muted),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: active || primary ? accent : muted)),
                ),
              ]),
            ),
          ),
        ),
      );
}
