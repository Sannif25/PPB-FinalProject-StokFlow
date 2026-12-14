import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _db;
  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'stokflow.db');
    return openDatabase(
      path,
      version: 1,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    final b = db.batch();
    b.execute('''
      CREATE TABLE categories(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        description TEXT)''');
    b.execute('''
      CREATE TABLE locations(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        code TEXT NOT NULL UNIQUE,
        description TEXT)''');
    b.execute('''
      CREATE TABLE items(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sku TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        category_id INTEGER NOT NULL REFERENCES categories(id),
        unit TEXT NOT NULL DEFAULT 'pcs',
        minimum_stock INTEGER NOT NULL DEFAULT 0 CHECK(minimum_stock >= 0),
        description TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL)''');
    b.execute('''
      CREATE TABLE stock_balances(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        item_id INTEGER NOT NULL REFERENCES items(id),
        location_id INTEGER NOT NULL REFERENCES locations(id),
        quantity INTEGER NOT NULL DEFAULT 0 CHECK(quantity >= 0),
        updated_at TEXT NOT NULL,
        UNIQUE(item_id, location_id))''');
    b.execute('''
      CREATE TABLE stock_transactions(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        transaction_code TEXT NOT NULL UNIQUE,
        type TEXT NOT NULL CHECK(type IN ('IN','OUT','MOVE','ADJUST')),
        transaction_date TEXT NOT NULL,
        reference TEXT,
        note TEXT,
        created_at TEXT NOT NULL)''');
    b.execute('''
      CREATE TABLE stock_transaction_details(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        transaction_id INTEGER NOT NULL REFERENCES stock_transactions(id),
        item_id INTEGER NOT NULL REFERENCES items(id),
        source_location_id INTEGER REFERENCES locations(id),
        destination_location_id INTEGER REFERENCES locations(id),
        quantity INTEGER NOT NULL,
        system_quantity INTEGER,
        physical_quantity INTEGER,
        difference INTEGER,
        reason TEXT)''');

    for (final c in ['Electronics', 'Office Supplies', 'Food & Beverage', 'Tools', 'Others']) {
      b.insert('categories', {'name': c});
    }
    for (final l in [
      ['Main Warehouse', 'WH-A'],
      ['Rack A1', 'RK-A1'],
      ['Rack B1', 'RK-B1'],
      ['Display Shop', 'SHOP'],
    ]) {
      b.insert('locations', {'name': l[0], 'code': l[1]});
    }
    await b.commit(noResult: true);
  }
}
