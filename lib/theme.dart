import 'package:flutter/material.dart';

import 'models/models.dart';

// ---- Design tokens (Desain App StokFlow Gelap) ----
const background = Color(0xff101115);
const surface = Color(0xff181a20);
const field = Color(0xff22242c);
const border = Color(0xff2d2f39);
const muted = Color(0xffa1a2b1);
const accent = Color(0xffff805c);
const onAccent = Color(0xff251510);
const blue = Color(0xff91aaff);
const green = Color(0xff84dfb5);
const gold = Color(0xfff6c57c);
const rose = Color(0xffff9a9b);
const violet = Color(0xffb5a1f7);
const slate = Color(0xff656e91);

/// Aplikasi hanya memakai tema gelap sesuai desain.
ThemeData buildTheme() {
  OutlineInputBorder outline(Color c) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: BorderSide(color: c));

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: background,
    canvasColor: surface,
    dividerColor: border,
    colorScheme: const ColorScheme.dark(
      primary: accent,
      onPrimary: onAccent,
      surface: surface,
      error: rose,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      shape: Border(bottom: BorderSide(color: border)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: field,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: outline(border),
      enabledBorder: outline(border),
      focusedBorder: outline(accent),
      errorBorder: outline(rose),
      focusedErrorBorder: outline(rose),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
    ),
    popupMenuTheme: const PopupMenuThemeData(color: field, surfaceTintColor: Colors.transparent),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: field,
      contentTextStyle: TextStyle(color: Colors.white),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: surface,
      selectedColor: accent.withValues(alpha: .18),
      side: const BorderSide(color: border),
      labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      checkmarkColor: accent,
    ),
    dividerTheme: const DividerThemeData(color: border, space: 1),
  );
}

// ---- Warna & ikon per jenis transaksi ----
Color typeColor(TxType t) => switch (t) {
      TxType.stockIn => green,
      TxType.stockOut => accent,
      TxType.move => blue,
      TxType.adjust => gold,
    };

IconData typeIcon(TxType t) => switch (t) {
      TxType.stockIn => Icons.move_to_inbox_outlined,
      TxType.stockOut => Icons.outbox_outlined,
      TxType.move => Icons.swap_horiz,
      TxType.adjust => Icons.tune,
    };

// ---- Ikon & warna per kategori barang (kategori berasal dari database) ----
const _palette = [accent, blue, green, gold, violet];

({IconData icon, Color tone}) categoryVisual(String? category) {
  final name = (category ?? '').toLowerCase();
  final icon = switch (name) {
    final n when n.contains('electronic') => Icons.devices_other_outlined,
    final n when n.contains('office') => Icons.edit_note,
    final n when n.contains('food') => Icons.restaurant_outlined,
    final n when n.contains('tool') => Icons.build_outlined,
    _ => Icons.inventory_2_outlined,
  };
  final tone = _palette[name.codeUnits.fold(0, (a, b) => a + b) % _palette.length];
  return (icon: icon, tone: tone);
}

// ---- Status stok ----
enum Health {
  safe('Stok aman', green),
  low('Stok rendah', gold),
  empty('Habis', rose);

  const Health(this.label, this.tone);
  final String label;
  final Color tone;
}

Health healthOf(int qty, int minimum) =>
    qty == 0 ? Health.empty : (qty <= minimum ? Health.low : Health.safe);
