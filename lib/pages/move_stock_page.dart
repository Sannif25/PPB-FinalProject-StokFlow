import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme.dart';
import 'stock_form_page.dart';

// Halaman pindah stok: wrapper tipis yang memakai ulang StockFormPage dengan tipe Move.
class MoveStockPage extends StatelessWidget {
  const MoveStockPage({
    super.key,
    this.onSaved,
    this.onCancel,
    this.initialItemId,
  });

  // Callback opsional setelah simpan/batal, dan barang yang langsung terpilih di form.
  final VoidCallback? onSaved;
  final VoidCallback? onCancel;
  final int? initialItemId;

  @override
  Widget build(BuildContext context) {
    // Satu-satunya pembeda dari halaman stok lain: tipe, warna, dan ikon khusus Move.
    return StockFormPage(
      type: TxType.move,
      tone: blue,
      icon: Icons.swap_horiz,
      initialItemId: initialItemId,
      // Jika tidak ada callback dari pemanggil, halaman cukup ditutup dengan Navigator.pop.
      onSaved: onSaved ?? () => Navigator.of(context).pop(),
      onCancel: onCancel ?? () => Navigator.of(context).pop(),
    );
  }
}