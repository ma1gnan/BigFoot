import 'package:flutter_test/flutter_test.dart';

import 'package:bigfoot/services/offline_map_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final service = OfflineMapService();

  test('Offline map pack contains three maps', () async {
    final maps = await service.loadMaps();

    expect(maps.length, 3);
  });

  test('All offline maps contain valid data', () async {
    final maps = await service.loadMaps();

    expect(maps.every((map) => map.isValid), isTrue);
  });

  test('Stone Mountain map loads', () async {
    final map = await service.getMapForTrail('Stone Mountain Loop');

    expect(map, isNotNull);
    expect(map!.route.length, greaterThan(1));
  });

  test('Lake Trail map loads', () async {
    final map = await service.getMapForTrail('Lake Trail');

    expect(map, isNotNull);
  });

  test('Pine Ridge map loads', () async {
    final map = await service.getMapForTrail('Pine Ridge Trail');

    expect(map, isNotNull);
  });

  test('Unknown trail returns no map', () async {
    final map = await service.getMapForTrail('Unknown Trail');

    expect(map, isNull);
  });

  test('Trail lookup ignores case and whitespace', () async {
    final map = await service.getMapForTrail('  lake trail  ');

    expect(map, isNotNull);
    expect(map!.trailName, 'Lake Trail');
  });
}
