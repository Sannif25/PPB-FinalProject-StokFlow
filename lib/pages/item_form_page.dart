import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/stock_provider.dart';

class ItemFormPage extends StatefulWidget {
  final Item? item;
  const ItemFormPage({super.key, this.item});
  @override
  State<ItemFormPage> createState() => _ItemFormPageState();
}

class _ItemFormPageState extends State<ItemFormPage> {
  final _form = GlobalKey<FormState>();
  late final _sku = TextEditingController(text: widget.item?.sku);
  late final _name = TextEditingController(text: widget.item?.name);
  late final _unit = TextEditingController(text: widget.item?.unit ?? 'pcs');
  late final _min = TextEditingController(text: '${widget.item?.minimumStock ?? 0}');
  late final _desc = TextEditingController(text: widget.item?.description);
  late int? _cat = widget.item?.categoryId;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_sku, _name, _unit, _min, _desc]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final p = context.read<StockProvider>();
    final msg = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    try {
      await p.saveItem(Item(
        id: widget.item?.id,
        sku: _sku.text,
        name: _name.text,
        categoryId: _cat!,
        unit: _unit.text,
        minimumStock: int.parse(_min.text.trim()),
        description: _desc.text,
      ));
      msg.showSnackBar(const SnackBar(content: Text('Barang disimpan.')));
      nav.pop();
    } on StockException catch (e) {
      msg.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cats = context.read<StockProvider>().categories;
    String? req(String? v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi.' : null;
    return Scaffold(
      appBar: AppBar(title: Text(widget.item == null ? 'Tambah Barang' : 'Ubah Barang')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(14), children: [
          TextFormField(controller: _sku, decoration: const InputDecoration(labelText: 'SKU'), textCapitalization: TextCapitalization.characters, validator: req),
          const SizedBox(height: 16),
          TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Nama barang'), validator: req),
          const SizedBox(height: 16),
          DropdownButtonFormField<int>(
            initialValue: _cat,
            decoration: const InputDecoration(labelText: 'Kategori'),
            items: [for (final c in cats) DropdownMenuItem(value: c.id, child: Text(c.name))],
            validator: (v) => v == null ? 'Pilih kategori terlebih dahulu.' : null,
            onChanged: (v) => _cat = v,
          ),
          const SizedBox(height: 16),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: TextFormField(controller: _unit, decoration: const InputDecoration(labelText: 'Satuan (pcs, box, kg)'), validator: req)),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _min,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Stok minimum'),
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  if (n == null) return 'Masukkan bilangan bulat.';
                  if (n < 0) return 'Tidak boleh negatif.';
                  return null;
                },
              ),
            ),
          ]),
          const SizedBox(height: 16),
          TextFormField(controller: _desc, maxLines: 3, decoration: const InputDecoration(labelText: 'Deskripsi (opsional)')),
          const SizedBox(height: 24),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.check, size: 18),
            label: const Text('Simpan barang'),
          ),
        ]),
      ),
        ),
      ),
    );
  }
}
