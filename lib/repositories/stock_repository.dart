import 'dart:math';

import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/models.dart';

class StockRepository {
  Future<Database> get _db => DatabaseHelper.instance.database;

  Future<int> quantityAt(int itemId, int locationId) async =>
      getQty(await _db, itemId, locationId);

  // ---- Primitives used inside a database transaction (see StockService) ----

  Future<int> getQty(DatabaseExecutor e, int itemId, int locationId) async {
    final r = await e.query('stock_balances',
        columns: ['quantity'],
        where: 'item_id = ? AND location_id = ?',
        whereArgs: [itemId, locationId]);
    return r.isEmpty ? 0 : r.first['quantity'] as int;
  }

  Future<void> setQty(DatabaseExecutor e, int itemId, int locationId, int qty) async {
    final now = DateTime.now().toIso8601String();
    final n = await e.update('stock_balances', {'quantity': qty, 'updated_at': now},
        where: 'item_id = ? AND location_id = ?', whereArgs: [itemId, locationId]);
    if (n == 0) {
      await e.insert('stock_balances', {
        'item_id': itemId,
        'location_id': locationId,
        'quantity': qty,
        'updated_at': now,
      });
    }
  }

  Future<int> insertTransaction(
      DatabaseExecutor e, TxType type, String date, String? reference, String? note) async {
    final now = DateTime.now();
    final code =
        'TRX-${DateFormat('yyyyMMdd-HHmmss').format(now)}-${Random().nextInt(9000) + 1000}';
    return e.insert('stock_transactions', {
      'transaction_code': code,
      'type': type.code,
      'transaction_date': date,
      'reference': reference,
      'note': note,
      'created_at': now.toIso8601String(),
    });
  }

  Future<void> insertDetail(
    DatabaseExecutor e, {
    required int transactionId,
    required int itemId,
    int? sourceId,
    int? destinationId,
    required int quantity,
    int? systemQty,
    int? physicalQty,
    int? difference,
    String? reason,
  }) async {
    await e.insert('stock_transaction_details', {
      'transaction_id': transactionId,
      'item_id': itemId,
      'source_location_id': sourceId,
      'destination_location_id': destinationId,
      'quantity': quantity,
      'system_quantity': systemQty,
      'physical_quantity': physicalQty,
      'difference': difference,
      'reason': reason,
    });
  }

  // ---- Queries ----

  Future<List<HistoryEntry>> history({
    TxType? type,
    int? itemId,
    String? fromDate,
    String? toDate,
    int? limit,
  }) async {
    final db = await _db;
    final where = <String>[];
    final args = <Object?>[];
    if (type != null) {
      where.add('t.type = ?');
      args.add(type.code);
    }
    if (itemId != null) {
      where.add('d.item_id = ?');
      args.add(itemId);
    }
    if (fromDate != null) {
      where.add('t.transaction_date >= ?');
      args.add(fromDate);
    }
    if (toDate != null) {
      where.add('t.transaction_date <= ?');
      args.add(toDate);
    }
    final rows = await db.rawQuery('''
      SELECT t.transaction_code, t.type, t.transaction_date, t.reference, t.note, t.created_at,
             d.quantity, d.system_quantity, d.physical_quantity, d.difference, d.reason,
             i.name AS item_name, i.sku, sl.name AS src_name, dl.name AS dst_name
      FROM stock_transaction_details d
      JOIN stock_transactions t ON t.id = d.transaction_id
      JOIN items i ON i.id = d.item_id
      LEFT JOIN locations sl ON sl.id = d.source_location_id
      LEFT JOIN locations dl ON dl.id = d.destination_location_id
      ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'}
      ORDER BY t.created_at DESC, t.id DESC
      ${limit != null ? 'LIMIT $limit' : ''}''', args);
    return rows.map(HistoryEntry.fromMap).toList();
  }

  /// Total quantity moved by Stock In / Stock Out transactions.
  Future<({int totalIn, int totalOut})> inOutTotals() async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT t.type, SUM(d.quantity) AS q FROM stock_transaction_details d
      JOIN stock_transactions t ON t.id = d.transaction_id
      WHERE t.type IN ('IN','OUT') GROUP BY t.type''');
    var tin = 0, tout = 0;
    for (final r in rows) {
      final q = (r['q'] as num?)?.toInt() ?? 0;
      if (r['type'] == 'IN') {
        tin = q;
      } else {
        tout = q;
      }
    }
    return (totalIn: tin, totalOut: tout);
  }

  /// Stok masuk/keluar per tanggal transaksi (yyyy-MM-dd) pada rentang [from]..[to].
  Future<Map<String, ({int inQty, int outQty})>> dailyFlow(String from, String to) async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT t.transaction_date AS d, t.type, SUM(dt.quantity) AS q
      FROM stock_transaction_details dt
      JOIN stock_transactions t ON t.id = dt.transaction_id
      WHERE t.type IN ('IN','OUT') AND t.transaction_date BETWEEN ? AND ?
      GROUP BY t.transaction_date, t.type''', [from, to]);
    final out = <String, ({int inQty, int outQty})>{};
    for (final r in rows) {
      final d = r['d'] as String;
      final q = (r['q'] as num?)?.toInt() ?? 0;
      final cur = out[d] ?? (inQty: 0, outQty: 0);
      out[d] = r['type'] == 'IN' ? (inQty: cur.inQty + q, outQty: cur.outQty) : (inQty: cur.inQty, outQty: cur.outQty + q);
    }
    return out;
  }
}
