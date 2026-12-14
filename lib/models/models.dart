enum TxType {
  stockIn('IN', 'Stock In'),
  stockOut('OUT', 'Stock Out'),
  move('MOVE', 'Move Stock'),
  adjust('ADJUST', 'Adjust Stock');

  final String code;
  final String label;
  const TxType(this.code, this.label);
  static TxType fromCode(String c) => values.firstWhere((t) => t.code == c);
}

/// Business-rule violation shown to the user (validation, insufficient stock, ...).
class StockException implements Exception {
  final String message;
  StockException(this.message);
  @override
  String toString() => message;
}

class Category {
  final int id;
  final String name;
  const Category(this.id, this.name);
  factory Category.fromMap(Map<String, Object?> m) =>
      Category(m['id'] as int, m['name'] as String);
}

class Location {
  final int id;
  final String name;
  final String code;
  const Location(this.id, this.name, this.code);
  factory Location.fromMap(Map<String, Object?> m) =>
      Location(m['id'] as int, m['name'] as String, m['code'] as String);
  String get label => '$name ($code)';
}

class Item {
  final int? id;
  final String sku, name, unit, description;
  final int categoryId, minimumStock, totalQty;
  final String? categoryName;

  const Item({
    this.id,
    required this.sku,
    required this.name,
    required this.categoryId,
    this.categoryName,
    this.unit = 'pcs',
    this.minimumStock = 0,
    this.description = '',
    this.totalQty = 0,
  });

  /// Low stock when quantity is at or below the minimum (FR-01).
  bool get isLow => totalQty <= minimumStock;

  factory Item.fromMap(Map<String, Object?> m) => Item(
        id: m['id'] as int,
        sku: m['sku'] as String,
        name: m['name'] as String,
        categoryId: m['category_id'] as int,
        categoryName: m['category_name'] as String?,
        unit: (m['unit'] as String?) ?? 'pcs',
        minimumStock: (m['minimum_stock'] as int?) ?? 0,
        description: (m['description'] as String?) ?? '',
        totalQty: (m['total_qty'] as num?)?.toInt() ?? 0,
      );
}

class LocationBalance {
  final String locationName, locationCode;
  final int quantity;
  const LocationBalance(this.locationName, this.locationCode, this.quantity);
}

class DashboardStats {
  final int totalItems, totalQty, lowStock, totalIn, totalOut;
  const DashboardStats({
    this.totalItems = 0,
    this.totalQty = 0,
    this.lowStock = 0,
    this.totalIn = 0,
    this.totalOut = 0,
  });
}

/// Stok masuk/keluar per rentang waktu, untuk grafik Pergerakan Stok di dashboard.
class FlowData {
  final String rangeText;
  final List<String> labels;
  final List<int> incoming, outgoing;
  const FlowData({
    this.rangeText = '',
    this.labels = const [],
    this.incoming = const [],
    this.outgoing = const [],
  });
  int get totalIn => incoming.fold(0, (a, b) => a + b);
  int get totalOut => outgoing.fold(0, (a, b) => a + b);
}

class HistoryEntry {
  final String code, date, createdAt, itemName, sku;
  final TxType type;
  final String? reference, note, reason, source, destination;
  final int quantity;
  final int? systemQty, physicalQty, difference;

  const HistoryEntry({
    required this.code,
    required this.date,
    required this.createdAt,
    required this.itemName,
    required this.sku,
    required this.type,
    required this.quantity,
    this.reference,
    this.note,
    this.reason,
    this.source,
    this.destination,
    this.systemQty,
    this.physicalQty,
    this.difference,
  });

  int get signedQty => switch (type) {
        TxType.stockIn => quantity,
        TxType.stockOut => -quantity,
        TxType.move => quantity,
        TxType.adjust => difference ?? 0,
      };

  String get locationText => switch (type) {
        TxType.stockIn => 'To ${destination ?? '-'}',
        TxType.stockOut => 'From ${source ?? '-'}',
        TxType.move => '${source ?? '-'} → ${destination ?? '-'}',
        TxType.adjust => 'At ${source ?? destination ?? '-'}',
      };

  factory HistoryEntry.fromMap(Map<String, Object?> m) => HistoryEntry(
        code: m['transaction_code'] as String,
        date: m['transaction_date'] as String,
        createdAt: m['created_at'] as String,
        itemName: m['item_name'] as String,
        sku: m['sku'] as String,
        type: TxType.fromCode(m['type'] as String),
        quantity: m['quantity'] as int,
        reference: m['reference'] as String?,
        note: m['note'] as String?,
        reason: m['reason'] as String?,
        source: m['src_name'] as String?,
        destination: m['dst_name'] as String?,
        systemQty: m['system_quantity'] as int?,
        physicalQty: m['physical_quantity'] as int?,
        difference: m['difference'] as int?,
      );
}
