import 'dart:convert';

import 'package:http/http.dart' as http;

import 'store.dart';

class Hadith {
  const Hadith(this.number, this.text, this.collection);
  final int number;
  final String text;
  final String collection;
}

/// Daily hadith from an-Nawawi's Forty Hadith, in English or Bangla.
///
/// Source: github.com/fawazahmed0/hadith-api (released under the Unlicense, public
/// domain). The whole collection (~35 KB) is downloaded once and kept on the phone,
/// so after the first successful download it works offline.
class HadithService {
  static const _base =
      'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions';

  /// Edition name for a language code: "eng-nawawi" or "ben-nawawi".
  static String editionFor(String languageCode) =>
      languageCode == 'bn' ? 'ben-nawawi' : 'eng-nawawi';

  /// Today's hadith, or null if the collection has never been downloaded and the
  /// phone is offline.
  static Future<Hadith?> today({
    DateTime? now,
    String edition = 'eng-nawawi',
  }) async {
    final all = await _collection(edition);
    if (all == null || all.isEmpty) return null;
    final d = now ?? DateTime.now();
    final dayOfYear = d.difference(DateTime(d.year)).inDays;
    return all[dayOfYear % all.length];
  }

  static Future<List<Hadith>?> _collection(String edition) async {
    // The English cache keeps its original key so existing installs stay offline.
    final cacheKey = edition == 'eng-nawawi'
        ? 'hadith_nawawi_v1'
        : 'hadith_${edition}_v1';
    final cached = await Store.getString(cacheKey);
    if (cached != null) {
      final parsed = parse(cached);
      if (parsed != null) return parsed;
    }
    for (final url in [
      '$_base/$edition.min.json',
      '$_base/$edition.json',
    ]) {
      try {
        final res = await http
            .get(Uri.parse(url))
            .timeout(const Duration(seconds: 15));
        if (res.statusCode != 200) continue;
        final body = utf8.decode(res.bodyBytes);
        final parsed = parse(body);
        if (parsed == null) continue;
        await Store.setString(cacheKey, body);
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
