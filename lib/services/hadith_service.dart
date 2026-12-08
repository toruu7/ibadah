import 'dart:convert';

import 'package:http/http.dart' as http;

import 'store.dart';

class Hadith {
  const Hadith(this.number, this.text, this.collection);
  final int number;
  final String text;
  final String collection;
}

/// Daily hadith from an-Nawawi's Forty Hadith.
///
/// Source: github.com/fawazahmed0/hadith-api (released under the Unlicense, public
/// domain). The whole collection (~35 KB) is downloaded once and kept on the phone,
/// so after the first successful download it works offline.
class HadithService {
  static const _cacheKey = 'hadith_nawawi_v1';
  static const _urls = [
    'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions/eng-nawawi.min.json',
    'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions/eng-nawawi.json',
  ];

  /// Today's hadith, or null if the collection has never been downloaded and the
  /// phone is offline.
  static Future<Hadith?> today({DateTime? now}) async {
    final all = await _collection();
    if (all == null || all.isEmpty) return null;
    final d = now ?? DateTime.now();
    final dayOfYear = d.difference(DateTime(d.year)).inDays;
    return all[dayOfYear % all.length];
  }

  static Future<List<Hadith>?> _collection() async {
    final cached = await Store.getString(_cacheKey);
    if (cached != null) {
      final parsed = parse(cached);
      if (parsed != null) return parsed;
    }
    for (final url in _urls) {
      try {
        final res = await http
            .get(Uri.parse(url))
            .timeout(const Duration(seconds: 15));
        if (res.statusCode != 200) continue;
        final body = utf8.decode(res.bodyBytes);
        final parsed = parse(body);
        if (parsed == null) continue;
        await Store.setString(_cacheKey, body);
        return parsed;
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  /// Parses the hadith-api edition format. Returns null if the shape is unexpected.
  static List<Hadith>? parse(String raw) {
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final name =
          (j['metadata'] as Map?)?['name'] as String? ??
          'Forty Hadith of an-Nawawi';
      final list = (j['hadiths'] as List).cast<Map<String, dynamic>>();
      final out = <Hadith>[];
      for (final h in list) {
        final text = (h['text'] as String? ?? '')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
        if (text.isEmpty) continue;
        out.add(Hadith((h['hadithnumber'] as num).toInt(), text, name));
      }
      return out.isEmpty ? null : out;
    } catch (_) {
      return null;
    }
  }
}
