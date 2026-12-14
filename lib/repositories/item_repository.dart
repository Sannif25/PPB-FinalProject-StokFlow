import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/models.dart';

class ItemRepository {
  Future<Database> get _db => DatabaseHelper.instance.database;

  Future<List<Category>> getCategories() async {
    final db = await _db;
    final r = await db.query('categories', orderBy: 'name');
    return r.map(Category.fromMap).toList();
  }

  Future<List<Location>> getLocations() async {
    final db = await _db;
    final r = await db.query('locations', orderBy: 'name');
    return r.map(Location.fromMap).toList();
  }

  /// Items with total quantity. If [locationId] is set, only items that have a
  /// balance row at that location are returned, with the quantity at that location.
  Future<List<Item>> getItems({String search = '', int? categoryId, int? locationId}) async {
    final db = await _db;
    final args = <Object?>[];
    final where = <String>[];
    var join = 'LEFT JOIN stock_balances sb ON sb.item_id = i.id';
    if (locationId != null) {
      join += ' AND sb.location_id = ?';
      args.add(locationId);
    }
    final q = search.trim();
    if (q.isNotEmpty) {
      where.add('(i.sku LIKE ? OR i.name LIKE ?)');
      args..add('%$q%')..add('%$q%');
    }
    if (categoryId != null) {
      where.add('i.category_id = ?');
      args.add(categoryId);
    }
    final rows = await db.rawQuery('''
      SELECT i.*, c.name AS category_name, COALESCE(SUM(sb.quantity), 0) AS total_qty
      FROM items i
      LEFT JOIN categories c ON c.id = i.category_id
      $join
      ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'}
      GROUP BY i.id
      ${locationId != null ? 'HAVING COUNT(sb.id) > 0' : ''}
      ORDER BY i.name COLLATE NOCASE''', args);
    return rows.map(Item.fromMap).toList();
  }

  Future<void> save(Item item) async {
    final db = await _db;
    final sku = item.sku.trim();
    final dup = await db.rawQuery(
      'SELECT id FROM items WHERE sku = ? COLLATE NOCASE AND id != ?',
      [sku, item.id ?? -1],
    );
    if (dup.isNotEmpty) throw StockException('SKU "$sku" is already used by another item.');

    final now = DateTime.now().toIso8601String();
    final values = {
      'sku': sku,
      'name': item.name.trim(),
      'category_id': item.categoryId,
      'unit': item.unit.trim(),
      'minimum_stock': item.minimumStock,
      'description': item.description.trim(),
      'updated_at': now,
    };
    if (item.id == null) {
      await db.insert('items', {...values, 'created_at': now});
    } else {
      await db.update('items', values, where: 'id = ?', whereArgs: [item.id]);
    }
  }

  /// Items with transaction history can never be deleted (FR-02).
  Future<void> delete(int id) async {
    final db = await _db;
    final n = Sqflite.firstIntValue(await db.rawQuery(
        'SELECT COUNT(*) FROM stock_transaction_details WHERE item_id = ?', [id]));
    if ((n ?? 0) > 0) {
      throw StockException('This item has transaction history and cannot be deleted.');
    }
    await db.transaction((txn) async {
      await txn.delete('stock_balances', where: 'item_id = ?', whereArgs: [id]);
      await txn.delete('items', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<List<LocationBalance>> balancesFor(int itemId) async {
    final db = await _db;
    final r = await db.rawQuery('''
      SELECT l.name, l.code, sb.quantity FROM stock_balances sb
      JOIN locations l ON l.id = sb.location_id
      WHERE sb.item_id = ? AND sb.quantity > 0 ORDER BY l.name''', [itemId]);
    return r
        .map((m) => LocationBalance(m['name'] as String, m['code'] as String, m['quantity'] as int))
        .toList();
  }
}
