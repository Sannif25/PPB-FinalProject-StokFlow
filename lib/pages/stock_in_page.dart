import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme.dart';
import 'stock_form_page.dart';

class StockInPage extends StatelessWidget {
  const StockInPage({
    super.key,
    this.onSaved,
    this.onCancel,
    this.initialItemId,
  });

  final VoidCallback? onSaved;
  final VoidCallback? onCancel;
  final int? initialItemId;

  @override
  Widget build(BuildContext context) {
    return StockFormPage(
      type: TxType.stockIn,
      tone: green,
      icon: Icons.move_to_inbox_outlined,
      initialItemId: initialItemId,
      onSaved: onSaved ?? () => Navigator.of(context).pop(),
      onCancel: onCancel ?? () => Navigator.of(context).pop(),
    );
  }
}
