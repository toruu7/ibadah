import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../core/hijri.dart';
import '../../core/prayer.dart';
import '../../core/prayer_calc.dart';
import '../../core/strings.dart';
import '../../services/format.dart';
import '../../state/providers.dart';

/// A month of prayer times, shareable as an image or a PDF for printing or for
/// relatives without the app.
///
/// The table is drawn by Flutter and captured as a picture, so Bangla text renders
/// correctly in both the image and the PDF (which embeds the same picture).
class TimetableScreen extends ConsumerStatefulWidget {
  const TimetableScreen({super.key});

  @override
  ConsumerState<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends ConsumerState<TimetableScreen> {
  final _boundary = GlobalKey();
  int _month = 0; // months from the current one
  bool _busy = false;

  static const _cols = [
    Prayer.fajr,
    Prayer.sunrise,
    Prayer.dhuhr,
    Prayer.asr,
    Prayer.maghrib,
    Prayer.isha,
  ];

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    final l = ref.watch(stringsProvider);
    final cs = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final first = DateTime(now.year, now.month + _month);
    final count = DateTime(first.year, first.month + 1, 0).day;
    final days = s.hasLocation
        ? PrayerCalc.daysForSettings(s, first, count)
        : const <PrayerDay>[];
    final monthName = Fmt.pattern(l, 'MMMM y', first);
    final h1 = HijriDate.of(first, s.hijriOffset);
    final h2 = HijriDate.of(days.isEmpty ? first : days.last.date, s.hijriOffset);
    final hijriRange = h1.month == h2.month
        ? '${l.hijriMonths[h1.month - 1]} ${l.n(h1.year)} ${l.ah}'
        : '${l.hijriMonths[h1.month - 1]} – ${l.hijriMonths[h2.month - 1]} '
              '${l.n(h2.year)} ${l.ah}';

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 80,
        forceMaterialTransparency: true,
        titleSpacing: 0,
        title: Text(
          l.monthlyTimetable,
          style: TextStyle(fontSize: 24, color: cs.primaryFixedDim),
        ),
        actions: [
          if (_busy)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            PopupMenuButton<bool>(
              tooltip: l.share,
              icon: Icon(Icons.ios_share, color: cs.tertiary),
              onSelected: (pdf) => _share(pdf: pdf, name: monthName),
              itemBuilder: (_) => [
                PopupMenuItem(value: false, child: Text(l.shareImage)),
                PopupMenuItem(value: true, child: Text(l.sharePdf)),
              ],
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: _month > 0 ? () => setState(() => _month--) : null,
                icon: const Icon(Icons.chevron_left),
                color: cs.tertiary,
              ),
              SizedBox(
                width: 170,
                child: Text(
                  monthName,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: cs.tertiary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                onPressed: _month < 11 ? () => setState(() => _month++) : null,
                icon: const Icon(Icons.chevron_right),
                color: cs.tertiary,
              ),
            ],
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 32),
              child: RepaintBoundary(
                key: _boundary,
                child: Container(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  padding: const EdgeInsets.all(8),
                  child: _Table(
                    l: l,
                    title: l.timetableTitle(monthName, s.city),
                    subtitle: hijriRange,
                    days: days,
                    cols: _cols,
                    hijriOffset: s.hijriOffset,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _share({required bool pdf, required String name}) async {
    setState(() => _busy = true);
    try {
      final boundary =
          _boundary.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = (await image.toByteData(
        format: ui.ImageByteFormat.png,
      ))!.buffer.asUint8List();
      image.dispose();

      final dir = await getTemporaryDirectory();
      final base = 'ibadah-${name.replaceAll(' ', '-')}';
      final File file;
      if (pdf) {
        final doc = pw.Document();
        final img = pw.MemoryImage(bytes);
        doc.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(24),
            build: (_) =>
                pw.Center(child: pw.Image(img, fit: pw.BoxFit.contain)),
          ),
        );
        file = File('${dir.path}/$base.pdf');
        await file.writeAsBytes(await doc.save());
      } else {
        file = File('${dir.path}/$base.png');
        await file.writeAsBytes(bytes);
      }
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: pdf ? 'application/pdf' : 'image/png')],
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class _Table extends StatelessWidget {
  const _Table({
    required this.l,
    required this.title,
    required this.subtitle,
    required this.days,
    required this.cols,
    required this.hijriOffset,
  });

  final L l;
  final String title;
  final String subtitle;
  final List<PrayerDay> days;
  final List<Prayer> cols;
  final int hijriOffset;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    const dateWidth = 58.0;
    const rowHeight = 30.0;

    Widget cell(String text, {TextStyle? style, double? width}) {
      final t = Text(
        text,
        textAlign: width == null ? TextAlign.center : TextAlign.start,
        maxLines: 1,
        style: style,
      );
      return width == null
          ? Expanded(child: t)
          : SizedBox(width: width, child: t);
    }

    final head = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w600,
      color: cs.tertiary,
    );
    const body = TextStyle(
      fontSize: 12.5,
      fontFeatures: [FontFeature.tabularFigures()],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: TextStyle(fontSize: 18, color: cs.primaryFixedDim)),
        const SizedBox(height: 2),
        Text(subtitle, style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant)),
        const SizedBox(height: 12),
        Row(
          children: [
            cell(l.date, style: head, width: dateWidth),
            for (final p in cols) cell(l.prayer(p), style: head),
          ],
        ),
        const SizedBox(height: 6),
        for (final d in days)
          Container(
            height: rowHeight,
            decoration: BoxDecoration(
              color: d.date == today
                  ? cs.primary.withValues(alpha: 0.18)
                  : d.date.day.isEven
                  ? cs.onSurface.withValues(alpha: 0.04)
                  : null,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              children: [
                cell(
                  '${l.n(d.date.day)} ${Fmt.pattern(l, 'EEE', d.date)}'
                  '${HijriDate.of(d.date, hijriOffset).isRamadan ? ' ☾' : ''}',
                  style: body.copyWith(color: cs.onSurfaceVariant),
                  width: dateWidth,
                ),
                for (final p in cols)
                  cell(Fmt.shortTime(l, d.timeOf(p)), style: body),
              ],
            ),
          ),
        const SizedBox(height: 10),
        Text(
          l.timetableFooter,
          style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
        ),
      ],
    );
  }
}
