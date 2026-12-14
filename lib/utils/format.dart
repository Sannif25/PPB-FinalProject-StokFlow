import '../models/models.dart';

/// Angka dengan pemisah ribuan titik, mis. 12.500 (gaya desain).
String fmt(int n) =>
    n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
const _monthsLong = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
];

String _two(int n) => n.toString().padLeft(2, '0');

/// 18 Jun
String shortDate(DateTime d) => '${d.day} ${_months[d.month - 1]}';

/// 12–18 Juni 2025
String rangeLabel(DateTime from, DateTime to) {
  if (from.month == to.month && from.year == to.year) {
    return '${from.day}–${to.day} ${_monthsLong[to.month - 1]} ${to.year}';
  }
  final left = from.year == to.year ? '${from.day} ${_monthsLong[from.month - 1]}' : '${from.day} ${_monthsLong[from.month - 1]} ${from.year}';
  return '$left–${to.day} ${_monthsLong[to.month - 1]} ${to.year}';
}

/// 18 Jun 2025 · 10:42 (tanggal transaksi + jam pencatatan)
String entryDate(HistoryEntry e) {
  final d = DateTime.tryParse(e.date);
  final c = DateTime.tryParse(e.createdAt);
  if (d == null) return e.date;
  final day = '${d.day} ${_months[d.month - 1]} ${d.year}';
  return c == null ? day : '$day · ${_two(c.hour)}:${_two(c.minute)}';
}
