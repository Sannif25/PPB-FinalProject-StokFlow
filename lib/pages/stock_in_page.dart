import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme.dart';
import 'stock_form_page.dart';

// Halaman stok masuk: wrapper tipis yang memakai ulang StockFormPage dengan tipe Stock In.
class StockInPage extends StatelessWidget {
  const StockInPage({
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
    // Satu-satunya pembeda dari halaman stok lain: tipe, warna, dan ikon khusus Stock In.
    return StockFormPage(
      type: TxType.stockIn,
      tone: green,
      icon: Icons.move_to_inbox_outlined,
      initialItemId: initialItemId,
      // Jika tidak ada callback dari pemanggil, halaman cukup ditutup dengan Navigator.pop.
      onSaved: onSaved ?? () => Navigator.of(context).pop(),
      onCancel: onCancel ?? () => Navigator.of(context).pop(),
    );
  }
}