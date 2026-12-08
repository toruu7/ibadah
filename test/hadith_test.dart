import 'package:flutter_test/flutter_test.dart';
import 'package:ibadah/services/hadith_service.dart';

void main() {
  test('parses the hadith-api edition format', () {
    const raw = '''
{"metadata":{"name":"Forty Hadith of an-Nawawi"},
 "hadiths":[
  {"hadithnumber":1,"arabicnumber":1,"text":"Actions are  by\\n intentions.","grades":[],"reference":{"book":1,"hadith":1}},
  {"hadithnumber":2,"arabicnumber":2,"text":"","grades":[],"reference":{"book":1,"hadith":2}}
 ]}''';
    final list = HadithService.parse(raw)!;
    expect(list.length, 1); // empty text skipped
    expect(list.first.number, 1);
    expect(list.first.text, 'Actions are by intentions.');
    expect(list.first.collection, 'Forty Hadith of an-Nawawi');
  });

  test('rejects unexpected shapes', () {
    expect(HadithService.parse('{}'), isNull);
    expect(HadithService.parse('nope'), isNull);
  });
}
