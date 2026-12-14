import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/stock_provider.dart';
import '../theme.dart';
import '../widgets/widgets.dart';

/// Satu form untuk Stock In / Stock Out / Move Stock / Adjust Stock (sliver).
/// Header halaman dirender oleh [HomeShell].
class StockFormPage extends StatefulWidget {
  const StockFormPage({
    super.key,
    required this.type,
    required this.tone,
    required this.icon,
    required this.onSaved,
    required this.onCancel,
    this.initialItemId,
  });
  // type menentukan perilaku form; tone/icon hanya tampilan; onSaved/onCancel menentukan navigasi setelahnya.
  final TxType type;
  final Color tone;
  final IconData icon;
  final int? initialItemId;
  final VoidCallback onSaved, onCancel;

  @override
  State<StockFormPage> createState() => _StockFormPageState();
}

class _StockFormPageState extends State<StockFormPage> {
  final _form = GlobalKey<FormState>();
  final _qty = TextEditingController();
  final _text = TextEditingController(); // referensi (IN) atau alasan (OUT/ADJUST)
  final _note = TextEditingController();
  late int? _itemId = widget.initialItemId;
  // _locId = lokasi asal, _toId = lokasi tujuan (Move), _available = stok tersedia di lokasi asal.
  int? _locId, _toId, _available;
  DateTime _date = DateTime.now();
  bool _saving = false;

  TxType get _t => widget.type;

  @override
  void dispose() {
    _qty.dispose();
    _text.dispose();
    _note.dispose();
    super.dispose();
  }

  // Mengambil stok barang di lokasi terpilih; hasilnya dipakai untuk info dan validasi jumlah.
  Future<void> _loadAvailable() async {
    if (_itemId == null || _locId == null) {
      setState(() => _available = null);
      return;
    }
    final a = await context.read<StockProvider>().quantityAt(_itemId!, _locId!);
    if (mounted) setState(() => _available = a);
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (d != null) setState(() => _date = d);
  }

  // Validasi form, lalu panggil metode provider sesuai jenis transaksi.
  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final p = context.read<StockProvider>();
    final msg = ScaffoldMessenger.of(context);
    final q = int.parse(_qty.text.trim());
    final note = _note.text;
    var ok = false;
    try {
      switch (_t) {
        case TxType.stockIn:
          await p.stockIn(_itemId!, _locId!, q, _date, reference: _text.text, note: note);
        case TxType.stockOut:
          await p.stockOut(_itemId!, _locId!, q, _date, reason: _text.text, note: note);
        case TxType.move:
          await p.move(_itemId!, _locId!, _toId!, q, _date, note: note);
        case TxType.adjust:
          await p.adjust(_itemId!, _locId!, q, _date, reason: _text.text, note: note);
      }
      ok = true;
      msg.showSnackBar(SnackBar(content: Text('${_t.label} berhasil dicatat.')));
    // StockException = pelanggaran aturan bisnis (pesannya ditampilkan); error lain memakai pesan umum.
    } on StockException catch (e) {
      msg.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      msg.showSnackBar(const SnackBar(content: Text('Gagal menyimpan. Tidak ada perubahan yang dilakukan.')));
    }
    if (!mounted) return;
    // Form tidak pindah halaman sendiri; ia hanya memanggil callback dari pemanggil (HomeShell).
    if (ok) {
      widget.onSaved();
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<StockProvider>();
    final color = widget.tone;
    // Label field menyesuaikan jenis transaksi.
    final locLabel = switch (_t) {
      TxType.stockIn => 'Lokasi tujuan',
      TxType.stockOut || TxType.move => 'Lokasi asal',
      TxType.adjust => 'Lokasi',
    };
    final qtyLabel = switch (_t) {
      TxType.stockIn => 'Jumlah masuk',
      TxType.stockOut => 'Jumlah keluar',
      TxType.move => 'Jumlah dipindahkan',
      TxType.adjust => 'Jumlah hasil hitung fisik',
    };
    final availLabel = _t == TxType.adjust ? 'Jumlah di sistem' : (_t == TxType.stockIn ? 'Stok saat ini' : 'Tersedia');
    final physical = int.tryParse(_qty.text.trim());

    List<DropdownMenuItem<int>> locItems() => [
          for (final l in p.locations) DropdownMenuItem(value: l.id, child: Text(l.label, overflow: TextOverflow.ellipsis)),
        ];

    return SliverToBoxAdapter(
      child: Panel(
        child: Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SectionTitle(_t.label, 'Lengkapi detail transaksi di bawah ini.', icon: ToneIcon(widget.icon, color)),
            const SizedBox(height: 17),
            // Memilih barang atau lokasi memicu pengambilan stok tersedia.
            DropdownButtonFormField<int>(
              initialValue: _itemId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Barang'),
              items: [
                for (final i in p.allItems) DropdownMenuItem(value: i.id, child: Text('${i.name} — ${i.sku}', overflow: TextOverflow.ellipsis)),
              ],
              validator: (v) => v == null ? 'Pilih barang terlebih dahulu.' : null,
              onChanged: (v) {
                _itemId = v;
                _loadAvailable();
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _locId,
              isExpanded: true,
              decoration: InputDecoration(labelText: locLabel),
              items: locItems(),
              validator: (v) => v == null ? 'Pilih lokasi terlebih dahulu.' : null,
              onChanged: (v) {
                _locId = v;
                _loadAvailable();
              },
            ),
            // Lokasi tujuan hanya ada di Move dan harus berbeda dari lokasi asal.
            if (_t == TxType.move) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: _toId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Lokasi tujuan'),
                items: locItems(),
                validator: (v) {
                  if (v == null) return 'Pilih lokasi tujuan.';
                  if (v == _locId) return 'Lokasi tujuan harus berbeda dari lokasi asal.';
                  return null;
                },
                onChanged: (v) => _toId = v,
              ),
            ],
            const SizedBox(height: 12),
            // Aturan jumlah: Adjust boleh 0; In/Out/Move harus > 0; Out/Move tidak boleh melebihi stok tersedia.
            TextFormField(
              controller: _qty,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: qtyLabel, hintText: '0'),
              onChanged: (_) => setState(() {}),
              validator: (v) {
                final n = int.tryParse((v ?? '').trim());
                if (n == null) return 'Masukkan jumlah unit yang valid.';
                if (_t == TxType.adjust) return n < 0 ? 'Jumlah tidak boleh negatif.' : null;
                if (n <= 0) return 'Masukkan jumlah unit yang valid.';
                if ((_t == TxType.stockOut || _t == TxType.move) && _available != null && n > _available!) {
                  return 'Jumlah melebihi ${fmt(_available!)} unit yang tersedia.';
                }
                return null;
              },
            ),
            if (_available != null)
              Padding(
                padding: const EdgeInsets.only(top: 7),
                child: Text('$availLabel: ${fmt(_available!)} unit', style: const TextStyle(color: muted, fontSize: 12)),
              ),
            // Khusus Adjust: selisih hitung fisik terhadap stok sistem dihitung langsung saat mengetik.
            if (_t == TxType.adjust && _available != null && physical != null && physical >= 0)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Selisih (fisik − sistem): ${physical - _available! > 0 ? '+' : ''}${physical - _available!}',
                  style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 13),
                ),
              ),
            const SizedBox(height: 12),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(9),
              child: InputDecorator(
                decoration: const InputDecoration(labelText: 'Tanggal', suffixIcon: Icon(Icons.calendar_today_outlined, size: 18)),
                child: Text(DateFormat('dd MMM yyyy').format(_date)),
              ),
            ),
            // Field ini berarti referensi (opsional) di Stock In, alasan (wajib) di Out/Adjust, dan tidak ada di Move.
            if (_t != TxType.move) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _text,
                decoration: InputDecoration(labelText: _t == TxType.stockIn ? 'Referensi (mis. nomor PO, opsional)' : 'Alasan'),
                validator: _t == TxType.stockIn ? null : (v) => (v == null || v.trim().isEmpty) ? 'Alasan wajib diisi.' : null,
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(controller: _note, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Catatan (opsional)')),
            const SizedBox(height: 15),
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton(onPressed: widget.onCancel, child: const Text('Batal')),
              // Tombol dinonaktifkan saat proses simpan agar tidak terkirim dua kali.
              FilledButton.icon(
                icon: const Icon(Icons.check, size: 18),
                onPressed: _saving ? null : _submit,
                label: const Text('Simpan transaksi'),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}