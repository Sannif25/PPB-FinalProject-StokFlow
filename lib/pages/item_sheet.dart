import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/stock_provider.dart';
import '../theme.dart';
import '../widgets/widgets.dart';
import 'home_shell.dart';
import 'item_form_page.dart';

enum _ItemAction { edit, delete, stockIn, stockOut }

/// Detail barang (stok per lokasi) + aksi: ubah, hapus, Stock In, Stock Out.
Future<void> showItemSheet(BuildContext context, Item item, GoTo go) async {
  final p = context.read<StockProvider>();
  final v = categoryVisual(item.categoryName);
  final h = healthOf(item.totalQty, item.minimumStock);

  final action = await showModalBottomSheet<_ItemAction>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (sheet) => SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          SectionTitle(item.name, '${item.sku} · ${item.categoryName ?? '-'} · satuan: ${item.unit}', icon: ToneIcon(v.icon, v.tone)),
          if (item.description.isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 10), child: Text(item.description, style: const TextStyle(color: muted, fontSize: 13))),
          const SizedBox(height: 15),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('${fmt(item.totalQty)} ${item.unit}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            StatusPill(h.label, h.tone),
          ]),
          const SizedBox(height: 4),
          Text('Stok minimum: ${fmt(item.minimumStock)} ${item.unit}', style: const TextStyle(color: muted, fontSize: 12)),
          const SizedBox(height: 8),
          FutureBuilder<List<LocationBalance>>(
            future: p.balancesFor(item.id!),
            builder: (_, snap) {
              if (!snap.hasData) {
                return const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: LinearProgressIndicator());
              }
              if (snap.data!.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('Belum ada stok di lokasi mana pun.', style: TextStyle(color: muted, fontSize: 13)),
                );
              }
              return Column(children: [
                for (final b in snap.data!) ...[
                  const Divider(color: border),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('${b.locationName} (${b.locationCode})', style: const TextStyle(color: muted)),
                    Text('${fmt(b.quantity)} ${item.unit}'),
                  ]),
                ],
              ]);
            },
          ),
          const SizedBox(height: 14),
          Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.end, crossAxisAlignment: WrapCrossAlignment.center, children: [
            TextButton.icon(
              onPressed: () => Navigator.pop(sheet, _ItemAction.edit),
              icon: const Icon(Icons.edit_outlined, size: 17),
              label: const Text('Ubah'),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: rose),
              onPressed: () => Navigator.pop(sheet, _ItemAction.delete),
              icon: const Icon(Icons.delete_outline, size: 17),
              label: const Text('Hapus'),
            ),
            OutlinedButton(onPressed: () => Navigator.pop(sheet, _ItemAction.stockOut), child: const Text('Stock Out')),
            FilledButton(onPressed: () => Navigator.pop(sheet, _ItemAction.stockIn), child: const Text('Stock In')),
          ]),
        ]),
      ),
    ),
  );

  if (!context.mounted || action == null) return;
  switch (action) {
    case _ItemAction.edit:
      openItemForm(context, item);
    case _ItemAction.delete:
      await _confirmDelete(context, item);
    case _ItemAction.stockIn:
      go(StockPage.stockIn, itemId: item.id);
    case _ItemAction.stockOut:
      go(StockPage.stockOut, itemId: item.id);
  }
}

void openItemForm(BuildContext context, [Item? item]) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => ItemFormPage(item: item)));

Future<void> _confirmDelete(BuildContext context, Item item) async {
  final p = context.read<StockProvider>();
  final msg = ScaffoldMessenger.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Hapus barang?'),
      content: Text('Hapus "${item.name}" (${item.sku})?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: rose, foregroundColor: onAccent),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );
  if (ok != true) return;
  try {
    await p.deleteItem(item.id!);
    msg.showSnackBar(const SnackBar(content: Text('Barang dihapus.')));
  } on StockException catch (e) {
    msg.showSnackBar(SnackBar(content: Text(e.message)));
  }
}
