import 'package:intl/intl.dart';

import '../database/database_helper.dart';
import '../models/models.dart';
import '../repositories/stock_repository.dart';

/// Business rules for stock movement. Every operation validates first, then
/// updates balances AND writes the transaction record inside ONE database
/// transaction, so both succeed or both roll back (NFR-07, TC-16).
class StockService {
  final StockRepository _repo = StockRepository();

  String _d(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
  String? _n(String? s) => (s == null || s.trim().isEmpty) ? null : s.trim();

  void _positive(int q) {
    if (q <= 0) throw StockException('Quantity must be a positive number.');
  }

  Future<void> stockIn({
    required int itemId,
    required int locationId,
    required int quantity,
    required DateTime date,
    String? reference,
    String? note,
  }) async {
    _positive(quantity);
    final db = await DatabaseHelper.instance.database;
    await db.transaction((txn) async {
      final cur = await _repo.getQty(txn, itemId, locationId);
      await _repo.setQty(txn, itemId, locationId, cur + quantity);
      final id = await _repo.insertTransaction(txn, TxType.stockIn, _d(date), _n(reference), _n(note));
      await _repo.insertDetail(txn,
          transactionId: id, itemId: itemId, destinationId: locationId, quantity: quantity);
    });
  }

  Future<void> stockOut({
    required int itemId,
    required int locationId,
    required int quantity,
    required DateTime date,
    required String reason,
    String? note,
  }) async {
    _positive(quantity);
    final db = await DatabaseHelper.instance.database;
    await db.transaction((txn) async {
      final cur = await _repo.getQty(txn, itemId, locationId);
      if (quantity > cur) {
        throw StockException('Insufficient stock. Available: $cur, requested: $quantity.');
      }
      await _repo.setQty(txn, itemId, locationId, cur - quantity);
      final id = await _repo.insertTransaction(txn, TxType.stockOut, _d(date), null, _n(note));
      await _repo.insertDetail(txn,
          transactionId: id,
          itemId: itemId,
          sourceId: locationId,
          quantity: quantity,
          reason: _n(reason));
    });
  }

  Future<void> move({
    required int itemId,
    required int fromId,
    required int toId,
    required int quantity,
    required DateTime date,
    String? note,
  }) async {
    if (fromId == toId) {
      throw StockException('Source and destination location must be different.');
    }
    _positive(quantity);
    final db = await DatabaseHelper.instance.database;
    await db.transaction((txn) async {
      final src = await _repo.getQty(txn, itemId, fromId);
      if (quantity > src) {
        throw StockException('Insufficient stock at source. Available: $src, requested: $quantity.');
      }
      final dst = await _repo.getQty(txn, itemId, toId);
      await _repo.setQty(txn, itemId, fromId, src - quantity);
      await _repo.setQty(txn, itemId, toId, dst + quantity);
      final id = await _repo.insertTransaction(txn, TxType.move, _d(date), null, _n(note));
      await _repo.insertDetail(txn,
          transactionId: id,
          itemId: itemId,
          sourceId: fromId,
          destinationId: toId,
          quantity: quantity);
    });
  }

  /// Difference = Physical - System; the balance is replaced by the physical count.
  Future<void> adjust({
    required int itemId,
    required int locationId,
    required int physicalQty,
    required DateTime date,
    required String reason,
    String? note,
  }) async {
    if (physicalQty < 0) throw StockException('Physical quantity cannot be negative.');
    final db = await DatabaseHelper.instance.database;
    await db.transaction((txn) async {
      final system = await _repo.getQty(txn, itemId, locationId);
      final diff = physicalQty - system;
      await _repo.setQty(txn, itemId, locationId, physicalQty);
      final id = await _repo.insertTransaction(txn, TxType.adjust, _d(date), null, _n(note));
      await _repo.insertDetail(txn,
          transactionId: id,
          itemId: itemId,
          sourceId: locationId,
          destinationId: locationId,
          quantity: diff.abs(),
          systemQty: system,
          physicalQty: physicalQty,
          difference: diff,
          reason: _n(reason));
    });
  }
}
