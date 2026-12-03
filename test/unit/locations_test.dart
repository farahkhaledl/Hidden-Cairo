import 'package:flutter_test/flutter_test.dart';
import 'package:hidden_cairo/core/constants/cairo_locations.dart';
import 'package:hidden_cairo/models/location.dart';

void main() {
  group('LocationCategory', () {
    test('defines exactly the five required categories', () {
      expect(
        LocationCategory.values.map((c) => c.label).toList(),
        const [
          'Historical',
          'Cultural',
          'Religious',
          'Architectural',
          'Hidden Gems',
        ],
      );
    });
  });

  group('CairoLocations', () {
    test('contains exactly the seven required locations in order', () {
      expect(
        CairoLocations.all.map((l) => l.name).toList(),
        const [
          'Sultan Hassan Mosque',
          'Saladin Citadel',
          'Al-Muizz Street',
          'Bab Zuweila',
          'Al-Azhar Mosque',
          'Mosque of Ibn Tulun',
          'Al-Rifa\'i Mosque',
        ],
      );
    });

    test('every location has unique id and populated fields', () {
      final ids = CairoLocations.all.map((l) => l.id).toSet();
      expect(ids.length, CairoLocations.all.length);

      for (final location in CairoLocations.all) {
        expect(location.id, isNotEmpty);
        expect(location.name, isNotEmpty);
        expect(location.description, isNotEmpty);
        expect(location.historicalFacts, isNotEmpty);
        expect(location.image, isNotEmpty);
        expect(location.address, isNotEmpty);
      }
    });

    test('byId and byCategory return expected locations', () {
      final cit = CairoLocations.byId('saladin_citadel');
      expect(cit?.name, 'Saladin Citadel');
      expect(CairoLocations.byId('missing'), isNull);

      for (final category in LocationCategory.values) {
        expect(CairoLocations.byCategory(category), isNotEmpty);
      }
    });
  });
}
