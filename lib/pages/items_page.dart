import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/stock_provider.dart';
import '../theme.dart';
import '../widgets/widgets.dart';
import 'home_shell.dart';
import 'item_sheet.dart';

const _all = 'Semua';
const _attention = 'Perlu perhatian';

/// Daftar barang (sliver). Pencarian, kategori & lokasi memakai filter database
/// di [StockProvider]; filter status stok diterapkan di sini.
class ItemsPage extends StatefulWidget {
  const ItemsPage({super.key, required this.go, this.attentionOnly = false});
  final GoTo go;
  final bool attentionOnly;

  @override
  State<ItemsPage> createState() => _ItemsPageState();
}

class _ItemsPageState extends State<ItemsPage> {
  late final _search = TextEditingController(text: context.read<StockProvider>().search);
  late String _status = widget.attentionOnly ? _attention : _all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<StockProvider>();
    final items = p.items.where((i) {
      final h = healthOf(i.totalQty, i.minimumStock);
      return _status == _all || _status == h.label || (_status == _attention && h != Health.safe);
    }).toList();

    return SliverMainAxisGroup(slivers: [
      SliverToBoxAdapter(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: () => openItemForm(context),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Tambah barang'),
            ),
          ),
          const SizedBox(height: 13),
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextField(
                controller: _search,
                onChanged: p.setSearch, // pencarian real-time
                decoration: const InputDecoration(hintText: 'Cari nama barang atau SKU…', prefixIcon: Icon(Icons.search, size: 19)),
              ),
              const SizedBox(height: 9),
              Row(children: [
                Expanded(
                  child: DropdownButtonFormField<int?>(
                    key: ValueKey('cat${p.filterCategory}'),
                    initialValue: p.filterCategory,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Kategori'),
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text(_all)),
                      for (final c in p.categories) DropdownMenuItem<int?>(value: c.id, child: Text(c.name, overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: p.setCategoryFilter,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<int?>(
                    key: ValueKey('loc${p.filterLocation}'),
                    initialValue: p.filterLocation,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Lokasi'),
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text(_all)),
                      for (final l in p.locations) DropdownMenuItem<int?>(value: l.id, child: Text(l.name, overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: p.setLocationFilter,
                  ),
                ),
              ]),
              const SizedBox(height: 9),
              DropdownButtonFormField<String>(
                initialValue: _status,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Status stok'),
                items: [for (final o in [_all, ...Health.values.map((h) => h.label), _attention]) DropdownMenuItem(value: o, child: Text(o))],
                onChanged: (v) => setState(() => _status = v ?? _all),
              ),
            ]),
          ),
          const SizedBox(height: 12),
        ]),
      ),
      DecoratedSliver(
        decoration: BoxDecoration(color: surface, border: Border.all(color: border), borderRadius: BorderRadius.circular(13)),
        sliver: SliverPadding(
          padding: const EdgeInsets.all(13),
          sliver: SliverMainAxisGroup(slivers: [
            if (items.isEmpty)
              const SliverToBoxAdapter(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('Tidak ada hasil. Coba ubah pencarian atau filter.', textAlign: TextAlign.center, style: TextStyle(color: muted)),
                  ),
                ),
              ),
            SliverList.builder(
              itemCount: items.length,
              itemBuilder: (_, i) => ItemTile(items[i], onTap: () => showItemSheet(context, items[i], widget.go)),
            ),
            SliverToBoxAdapter(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Divider(color: border),
                Text('Menampilkan ${fmt(items.length)} dari ${fmt(p.allItems.length)} barang', style: const TextStyle(color: muted, fontSize: 11)),
              ]),
            ),
          ]),
        ),
      ),
    ]);
  }
}
