import 'package:car_vitals/logic/manual_links.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a known maker opens its owner site', () {
    final l = manualLinkFor(year: 2016, make: 'Nissan', model: 'Rogue');
    expect(l.url.host, 'www.nissanusa.com');
    expect(l.label, "Nissan's owner site");
  });

  test('matching ignores case and spaces', () {
    expect(manualLinkFor(year: 2020, make: ' mazda ').url.host, 'www.mazdausa.com');
  });

  test('an unknown maker gets a search for the exact car', () {
    final l = manualLinkFor(year: 2019, make: 'Ford', model: 'F-150');
    expect(l.url.host, 'www.google.com');
    expect(l.url.queryParameters['q'], "2019 Ford F-150 owner's manual");
    expect(l.label, 'A web search');
  });

  test('a car typed without a make still searches', () {
    expect(manualLinkFor(year: 2001).url.queryParameters['q'], "2001 owner's manual");
  });
}
