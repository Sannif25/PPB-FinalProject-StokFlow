import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme.dart';
import '../utils/format.dart';

export '../utils/format.dart';

// ---------------------------------------------------------------------------

class ToneIcon extends StatelessWidget {
  const ToneIcon(this.icon, this.tone, {super.key, this.filled = false});
  final IconData icon;
  final Color tone;
  final bool filled;

  @override
  Widget build(BuildContext context) => Container(
        height: 34,
        width: 34,
        decoration: BoxDecoration(
          color: filled ? tone : tone.withValues(alpha: .15),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: filled ? onAccent : tone, size: 19),
      );
}

class Panel extends StatelessWidget {
  const Panel(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(13)});
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: surface,
          border: Border.all(color: border),
          borderRadius: BorderRadius.circular(13),
        ),
        child: child,
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, this.subtitle,
      {super.key, this.icon, this.action});
  final String title, subtitle;
  final Widget? icon, action;

  @override
  Widget build(BuildContext context) =>
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (icon != null) ...[icon!, const SizedBox(width: 8)],
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.25)),
            const SizedBox(height: 3),
            Text(subtitle, style: const TextStyle(color: muted, fontSize: 12)),
          ]),
        ),
        if (action != null) action!,
      ]);
}

class StatusPill extends StatelessWidget {
  const StatusPill(this.label, this.tone, {super.key});
  final String label;
  final Color tone;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
            color: tone.withValues(alpha: .13),
            borderRadius: BorderRadius.circular(6)),
        child: Text(label,
            style: TextStyle(
                color: tone,
                fontSize: 10,
                height: 1.2,
                fontWeight: FontWeight.w700)),
      );
}

class Legend extends StatelessWidget {
  const Legend(this.label, this.color, {super.key, this.count});
  final String label;
  final Color color;
  final int? count;

  @override
  Widget build(BuildContext context) => Row(
          mainAxisSize: count == null ? MainAxisSize.min : MainAxisSize.max,
          children: [
            Container(
                width: 7,
                height: 7,
                decoration:
                    BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 5),
            Text(label, style: const TextStyle(color: muted, fontSize: 11)),
            if (count != null) ...[
              const Spacer(),
              Text(fmt(count!),
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 12)),
            ],
          ]);
}

class Metric extends StatelessWidget {
  const Metric(this.label, this.value, this.caption, this.icon, this.tone,
      {super.key});
  final String label, caption;
  final int value;
  final IconData icon;
  final Color tone;

  @override
  Widget build(BuildContext context) => Panel(
        padding: const EdgeInsets.all(10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            SizedBox(width: 27, height: 27, child: ToneIcon(icon, tone)),
            const SizedBox(width: 7),
            Expanded(
                child: Text(label,
                    style: const TextStyle(
                        fontSize: 12,
                        color: muted,
                        fontWeight: FontWeight.w700))),
          ]),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(fmt(value),
                style: const TextStyle(
                    fontSize: 24, fontWeight: FontWeight.w800, height: 1.15)),
          ),
          const SizedBox(height: 4),
          Text(caption, style: const TextStyle(fontSize: 10, color: muted)),
        ]),
      );
}

// ---------------------------------------------------------------------------

/// Baris daftar: ikon di kiri, judul + subjudul, lalu kolom kanan.
/// Tinggi mengikuti isi (tidak memakai ListTile) sehingga tidak bisa overflow.
class _TileRow extends StatelessWidget {
  const _TileRow({
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.onTap,
  });
  final Widget leading, trailing;
  final String title, subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Column(children: [
        const Divider(color: border, height: 1),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              leading,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 13,
                              height: 1.25,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text(subtitle,
                          style: const TextStyle(
                              color: muted, fontSize: 11, height: 1.3)),
                    ]),
              ),
              const SizedBox(width: 8),
              trailing,
            ]),
          ),
        ),
      ]);
}

class ItemTile extends StatelessWidget {
  const ItemTile(this.item, {super.key, required this.onTap, this.trailing});
  final Item item;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final v = categoryVisual(item.categoryName);
    final h = healthOf(item.totalQty, item.minimumStock);
    return _TileRow(
      onTap: onTap,
      leading: ToneIcon(v.icon, v.tone),
      title: item.name,
      subtitle: '${item.sku} · ${item.categoryName ?? '-'}',
      trailing: trailing ??
          Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${fmt(item.totalQty)} ${item.unit}',
                    style: const TextStyle(
                        fontSize: 11,
                        height: 1.25,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                StatusPill(h.label, h.tone),
              ]),
    );
  }
}

class HistoryTile extends StatelessWidget {
  const HistoryTile(this.entry, {super.key, this.full = false});
  final HistoryEntry entry;
  final bool full;

  @override
  Widget build(BuildContext context) {
    final c = typeColor(entry.type);
    final q = entry.signedQty;
    final qText =
        entry.type == TxType.move ? fmt(q) : '${q > 0 ? '+' : ''}${fmt(q)}';
    final qColor =
        entry.type == TxType.move || q == 0 ? muted : (q < 0 ? rose : green);
    return _TileRow(
      onTap: () => showHistoryDetail(context, entry),
      leading: ToneIcon(typeIcon(entry.type), c),
      title: entry.itemName,
      subtitle: full
          ? '${entryDate(entry)}\n${entry.locationText}'
          : entryDate(entry),
      trailing: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(qText,
                style: TextStyle(
                    color: qColor,
                    fontSize: 12,
                    height: 1.25,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            StatusPill(entry.type.label, c),
          ]),
    );
  }
}

void showHistoryDetail(BuildContext context, HistoryEntry e) {
  final rows = <(String, String)>[
    ('Kode transaksi', e.code),
    ('Jenis', e.type.label),
    ('Barang', '${e.itemName} (${e.sku})'),
    ('Lokasi', e.locationText),
    if (e.type == TxType.adjust) ...[
      ('Jumlah sistem', fmt(e.systemQty ?? 0)),
      ('Jumlah fisik', fmt(e.physicalQty ?? 0)),
      ('Selisih', '${(e.difference ?? 0) > 0 ? '+' : ''}${e.difference ?? 0}'),
    ] else
      ('Jumlah', fmt(e.quantity)),
    ('Tanggal', e.date),
    if (e.reason != null) ('Alasan', e.reason!),
    if (e.reference != null) ('Referensi', e.reference!),
    if (e.note != null) ('Catatan', e.note!),
    ('Dicatat pada', e.createdAt.replaceFirst('T', ' ').split('.').first),
  ];
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTitle('Detail Transaksi', e.code,
                  icon: ToneIcon(typeIcon(e.type), typeColor(e.type))),
              const SizedBox(height: 10),
              for (final r in rows) ...[
                const Divider(color: border),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                            width: 120,
                            child: Text(r.$1,
                                style: const TextStyle(
                                    color: muted, fontSize: 13))),
                        Expanded(
                            child: Text(r.$2,
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600))),
                      ]),
                ),
              ],
            ]),
      ),
    ),
  );
}
