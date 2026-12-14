import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme.dart';
import 'stock_form_page.dart';

class AdjustStockPage extends StatelessWidget {
  const AdjustStockPage({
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
      type: TxType.adjust,
      tone: gold,
      icon: Icons.tune,
      initialItemId: initialItemId,
      onSaved: onSaved ?? () => Navigator.of(context).pop(),
      onCancel: onCancel ?? () => Navigator.of(context).pop(),
    );
  }
}
