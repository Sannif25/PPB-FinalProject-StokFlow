import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/models.dart';
import '../repositories/item_repository.dart';
import '../repositories/stock_repository.dart';
import '../services/stock_service.dart';
import '../utils/format.dart';

class StockProvider extends ChangeNotifier {
  final _items = ItemRepository();
  final _stock = StockRepository();
  final _service = StockService();

  bool loading = true;
  String? error;

  List<Category> categories = [];
  List<Location> locations = [];
  List<Item> allItems = []; // unfiltered (dropdowns, dashboard)
  List<Item> items = []; // filtered (Item List)
  List<HistoryEntry> history = [];
  List<HistoryEntry> recent = [];
  DashboardStats stats = const DashboardStats();

  // Grafik Pergerakan Stok (dashboard): 7 / 14 / 30 hari terakhir
  static const flowPeriods = [7, 14, 30];
  static const flowPeriodNames = ['7 hari terakhir', '14 hari terakhir', '30 hari terakhir'];
  int flowPeriod = 0;
  FlowData flow = const FlowData();

  // Item list filters
  String search = '';
  int? filterCategory, filterLocation;

  // History filters
  TxType? historyType;
  int? historyItem;
  DateTimeRange? historyRange;

  List<Item> get lowStockItems => allItems.where((i) => i.isLow).toList();

  Future<void> init() async {
    try {
      categories = await _items.getCategories();
      locations = await _items.getLocations();
      await refresh();
    } catch (e) {
      error = e.toString();
    }
    loading = false;
    notifyListeners();
  }

  Future<void> refresh() async {
    allItems = await _items.getItems();
    items = await _items.getItems(
        search: search, categoryId: filterCategory, locationId: filterLocation);
    final io = await _stock.inOutTotals();
    stats = DashboardStats(
      totalItems: allItems.length,
      totalQty: allItems.fold(0, (s, i) => s + i.totalQty),
      lowStock: lowStockItems.length,
      totalIn: io.totalIn,
      totalOut: io.totalOut,
    );
    recent = await _stock.history(limit: 5);
    await _loadFlow();
    await _loadHistory(notify: false);
    notifyListeners();
  }

  // ---- Grafik pergerakan stok ----
  Future<void> setFlowPeriod(int index) async {
    flowPeriod = index;
    await _loadFlow();
    notifyListeners();
  }

  Future<void> _loadFlow() async {
    final days = flowPeriods[flowPeriod];
    final now = DateTime.now();
    final end = DateTime(now.year, now.month, now.day);
    final start = end.subtract(Duration(days: days - 1));
    final f = DateFormat('yyyy-MM-dd');
    final daily = await _stock.dailyFlow(f.format(start), f.format(end));

    // Bagi rentang menjadi maksimal 7 titik (7 hari → 1 hari, 14 → 2, 30 → 5 hari).
    final size = (days / 7).ceil();
    final labels = <String>[];
    final incoming = <int>[], outgoing = <int>[];
    for (var offset = 0; offset < days; offset += size) {
      var i = 0, o = 0;
      for (var k = offset; k < offset + size && k < days; k++) {
        final v = daily[f.format(start.add(Duration(days: k)))];
        if (v != null) {
          i += v.inQty;
          o += v.outQty;
        }
      }
      labels.add(shortDate(start.add(Duration(days: offset))));
      incoming.add(i);
      outgoing.add(o);
    }
    flow = FlowData(
      rangeText: rangeLabel(start, end),
      labels: labels,
      incoming: incoming,
      outgoing: outgoing,
    );
  }

  // ---- Filters ----
  Future<void> setSearch(String v) async {
    search = v;
    await _loadItems();
  }

  Future<void> setCategoryFilter(int? v) async {
    filterCategory = v;
    await _loadItems();
  }

  Future<void> setLocationFilter(int? v) async {
    filterLocation = v;
    await _loadItems();
  }

  Future<void> _loadItems() async {
    items = await _items.getItems(
        search: search, categoryId: filterCategory, locationId: filterLocation);
    notifyListeners();
  }

  Future<void> setHistoryType(TxType? v) async {
    historyType = v;
    await _loadHistory();
  }

  Future<void> setHistoryItem(int? v) async {
    historyItem = v;
    await _loadHistory();
  }

  Future<void> setHistoryRange(DateTimeRange? v) async {
    historyRange = v;
    await _loadHistory();
  }

  Future<void> clearHistoryFilters() async {
    historyType = null;
    historyItem = null;
    historyRange = null;
    await _loadHistory();
  }

  Future<void> _loadHistory({bool notify = true}) async {
    final f = DateFormat('yyyy-MM-dd');
    history = await _stock.history(
      type: historyType,
      itemId: historyItem,
      fromDate: historyRange == null ? null : f.format(historyRange!.start),
      toDate: historyRange == null ? null : f.format(historyRange!.end),
    );
    if (notify) notifyListeners();
  }

  // ---- Items ----
  Future<void> saveItem(Item item) async {
    await _items.save(item);
    await refresh();
  }

  Future<void> deleteItem(int id) async {
    await _items.delete(id);
    await refresh();
  }

  Future<List<LocationBalance>> balancesFor(int itemId) => _items.balancesFor(itemId);
  Future<int> quantityAt(int itemId, int locationId) => _stock.quantityAt(itemId, locationId);

  // ---- Transactions ----
  Future<void> stockIn(int itemId, int locId, int qty, DateTime date,
      {String? reference, String? note}) async {
    await _service.stockIn(
        itemId: itemId, locationId: locId, quantity: qty, date: date, reference: reference, note: note);
    await refresh();
  }

  Future<void> stockOut(int itemId, int locId, int qty, DateTime date,
      {required String reason, String? note}) async {
    await _service.stockOut(
        itemId: itemId, locationId: locId, quantity: qty, date: date, reason: reason, note: note);
    await refresh();
  }

  Future<void> move(int itemId, int fromId, int toId, int qty, DateTime date, {String? note}) async {
    await _service.move(
        itemId: itemId, fromId: fromId, toId: toId, quantity: qty, date: date, note: note);
    await refresh();
  }

  Future<void> adjust(int itemId, int locId, int physical, DateTime date,
      {required String reason, String? note}) async {
    await _service.adjust(
        itemId: itemId, locationId: locId, physicalQty: physical, date: date, reason: reason, note: note);
    await refresh();
  }
}
