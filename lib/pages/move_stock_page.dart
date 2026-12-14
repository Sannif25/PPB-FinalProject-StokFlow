import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme.dart';
import 'stock_form_page.dart';

class MoveStockPage extends StatelessWidget {
  const MoveStockPage({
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
      type: TxType.move,
      tone: blue,
      icon: Icons.swap_horiz,
      initialItemId: initialItemId,
      onSaved: onSaved ?? () => Navigator.of(context).pop(),
      onCancel: onCancel ?? () => Navigator.of(context).pop(),
    );
  }
}
