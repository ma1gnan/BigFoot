import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:bigfoot/database/database_helper.dart';
import 'package:bigfoot/models/trail.dart';
import 'package:bigfoot/models/hike_record.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  final helper = DatabaseHelper.instance;

  Trail createTrail({
    int? id,
    String name = 'Test Trail',
    double distance = 3.5,
    String difficulty = 'Easy',
    String terrain = 'Forest',
    int estimatedMinutes = 90,
    String condition = 'Dry',
    String notes = 'Test trail notes',
  }) {
    return Trail(
      id: id,
      name: name,
      distance: distance,
      difficulty: difficulty,
      terrain: terrain,
      estimatedMinutes: estimatedMinutes,
      condition: condition,
      notes: notes,
      updatedAt: '2026-12-05T12:00:00Z',
    );
  }

  HikeRecord createHike({
    int? id,
    required int trailId,
    double distance = 2.5,
    int durationSeconds = 1800,
    double elevationGain = 250.0,
    String notes = '',
    int rating = 0,
    String completedAt = '2026-12-05T13:00:00Z',
  }) {
    return HikeRecord(
      id: id,
      trailId: trailId,
      distance: distance,
      durationSeconds: durationSeconds,
      elevationGain: elevationGain,
      completedAt: completedAt,
      notes: notes,
      rating: rating,
    );
  }

  setUp(() async {
    await helper.configureTestDatabase(inMemoryDatabasePath);

    await helper.database;
  });

  tearDown(() async {
    await helper.resetDatabaseConfiguration();
  });

  group('Database initialization', () {
    test('T1: Required database tables exist', () async {
      final db = await helper.database;

      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master "
        "WHERE type = 'table'",
      );

      final names = tables.map((table) => table['name']).toList();

      expect(names, contains('trails'));
      expect(names, contains('hike_records'));

      final foreignKeys = await db.rawQuery('PRAGMA foreign_keys');

      expect(foreignKeys.first['foreign_keys'], 1);
    });
  });

  group('Trail CRUD operations', () {
    test('T2: Create a trail', () async {
      final id = await helper.insertTrail(createTrail());

      expect(id, greaterThan(0));

      final trails = await helper.getTrails();

      expect(trails.length, 1);
      expect(trails.first.name, 'Test Trail');
    });

    test('T3: Read all trails', () async {
      await helper.insertTrail(createTrail(name: 'Lake Trail'));

      await helper.insertTrail(createTrail(name: 'Mountain Trail'));

      final trails = await helper.getTrails();

      expect(trails.length, 2);
      expect(trails.first.name, 'Lake Trail');
      expect(trails.last.name, 'Mountain Trail');
    });

    test('T4: Read trail by ID', () async {
      final id = await helper.insertTrail(createTrail(name: 'Lake Trail'));

      final trail = await helper.getTrailById(id);

      expect(trail, isNotNull);
      expect(trail!.id, id);
      expect(trail.name, 'Lake Trail');
      expect(trail.distance, 3.5);
    });

    test('T5: Update a trail', () async {
      final id = await helper.insertTrail(createTrail());

      final updated = await helper.updateTrail(
        createTrail(
          id: id,
          name: 'Updated Trail',
          distance: 4.0,
          difficulty: 'Moderate',
        ),
      );

      expect(updated, 1);

      final trail = await helper.getTrailById(id);

      expect(trail!.name, 'Updated Trail');
      expect(trail.distance, 4.0);
      expect(trail.difficulty, 'Moderate');
    });

    test('T6: Delete a trail', () async {
      final id = await helper.insertTrail(createTrail());

      final deleted = await helper.deleteTrail(id);

      expect(deleted, 1);
      expect(await helper.getTrails(), isEmpty);
      expect(await helper.getTrailById(id), isNull);
    });

    test('T7: Reject an empty trail name', () async {
      await expectLater(
        helper.insertTrail(createTrail(name: '   ')),
        throwsA(isA<DatabaseException>()),
      );

      expect(await helper.getTrails(), isEmpty);
    });

    test('T8: Reject a negative trail distance', () async {
      await expectLater(
        helper.insertTrail(createTrail(distance: -2.0)),
        throwsA(isA<DatabaseException>()),
      );

      expect(await helper.getTrails(), isEmpty);
    });

    test('T9: Reject invalid estimated duration', () async {
      await expectLater(
        helper.insertTrail(createTrail(estimatedMinutes: 0)),
        throwsA(isA<DatabaseException>()),
      );

      expect(await helper.getTrails(), isEmpty);
    });
  });

  group('Hiking record CRUD operations', () {
    test('T10: Create a hiking record', () async {
      final trailId = await helper.insertTrail(createTrail());

      final hikeId = await helper.insertHike(createHike(trailId: trailId));

      expect(hikeId, greaterThan(0));

      final hikes = await helper.getHikes();

      expect(hikes.length, 1);
      expect(hikes.first.trailId, trailId);
      expect(hikes.first.distance, 2.5);
      expect(hikes.first.durationSeconds, 1800);
    });

    test('T11: Read hiking history', () async {
      final trailId = await helper.insertTrail(createTrail());

      await helper.insertHike(
        createHike(
          trailId: trailId,
          distance: 2.0,
          completedAt: '2026-12-04T13:00:00Z',
        ),
      );

      await helper.insertHike(
        createHike(
          trailId: trailId,
          distance: 3.0,
          completedAt: '2026-12-05T13:00:00Z',
        ),
      );

      final hikes = await helper.getHikes();

      expect(hikes.length, 2);
      expect(hikes.first.distance, 3.0);
      expect(hikes.last.distance, 2.0);
    });

    test('T12: Filter hikes by trail ID', () async {
      final firstTrailId = await helper.insertTrail(
        createTrail(name: 'First Trail'),
      );

      final secondTrailId = await helper.insertTrail(
        createTrail(name: 'Second Trail'),
      );

      await helper.insertHike(createHike(trailId: firstTrailId));

      await helper.insertHike(createHike(trailId: firstTrailId));

      await helper.insertHike(createHike(trailId: secondTrailId));

      final hikes = await helper.getHikesForTrail(firstTrailId);

      expect(hikes.length, 2);

      expect(hikes.every((hike) => hike.trailId == firstTrailId), isTrue);
    });

    test('T13: Update a hike review', () async {
      final trailId = await helper.insertTrail(createTrail());

      final hikeId = await helper.insertHike(createHike(trailId: trailId));

      final updated = await helper.updateHike(
        createHike(
          id: hikeId,
          trailId: trailId,
          rating: 5,
          notes: 'Excellent hiking experience!',
        ),
      );

      expect(updated, 1);

      final hikes = await helper.getHikes();

      expect(hikes.first.rating, 5);
      expect(hikes.first.notes, 'Excellent hiking experience!');

      expect(hikes.first.distance, 2.5);
      expect(hikes.first.durationSeconds, 1800);
      expect(hikes.first.elevationGain, 250.0);
    });

    test('T14: Delete a hike but preserve its trail', () async {
      final trailId = await helper.insertTrail(createTrail());

      final hikeId = await helper.insertHike(createHike(trailId: trailId));

      final deleted = await helper.deleteHike(hikeId);

      expect(deleted, 1);
      expect(await helper.getHikes(), isEmpty);

      expect(await helper.getTrailById(trailId), isNotNull);
    });
  });

  group('Database relationship constraints', () {
    test('T15: Reject a nonexistent parent trail', () async {
      await expectLater(
        helper.insertHike(createHike(trailId: 999999)),
        throwsA(isA<DatabaseException>()),
      );

      expect(await helper.getHikes(), isEmpty);
    });

    test('T16: Cascade deletion removes linked hikes', () async {
      final firstTrailId = await helper.insertTrail(
        createTrail(name: 'First Trail'),
      );

      final secondTrailId = await helper.insertTrail(
        createTrail(name: 'Second Trail'),
      );

      await helper.insertHike(createHike(trailId: firstTrailId));

      await helper.insertHike(createHike(trailId: firstTrailId));

      await helper.insertHike(createHike(trailId: secondTrailId));

      await helper.deleteTrail(firstTrailId);

      expect(await helper.getHikesForTrail(firstTrailId), isEmpty);

      final remainingHikes = await helper.getHikes();

      expect(remainingHikes.length, 1);

      expect(remainingHikes.first.trailId, secondTrailId);

      expect(await helper.getTrailById(secondTrailId), isNotNull);
    });
  });

  group('Dashboard aggregate calculations', () {
    test('T17: Calculate total completed hikes', () async {
      expect(await helper.getTotalHikes(), 0);

      final trailId = await helper.insertTrail(createTrail());

      await helper.insertHike(createHike(trailId: trailId));

      await helper.insertHike(createHike(trailId: trailId));

      await helper.insertHike(createHike(trailId: trailId));

      expect(await helper.getTotalHikes(), 3);
    });

    test('T18: Calculate total hiking distance', () async {
      expect(await helper.getTotalDistance(), 0.0);

      final trailId = await helper.insertTrail(createTrail());

      await helper.insertHike(createHike(trailId: trailId, distance: 2.5));

      await helper.insertHike(createHike(trailId: trailId, distance: 3.5));

      expect(await helper.getTotalDistance(), closeTo(6.0, 0.0001));
    });

    test('T19: Calculate total elevation gain', () async {
      expect(await helper.getTotalElevation(), 0.0);

      final trailId = await helper.insertTrail(createTrail());

      await helper.insertHike(
        createHike(trailId: trailId, elevationGain: 250.0),
      );

      await helper.insertHike(
        createHike(trailId: trailId, elevationGain: 450.0),
      );

      expect(await helper.getTotalElevation(), closeTo(700.0, 0.0001));
    });
  });

  group('Hiking record validation', () {
    test('T20: Reject an invalid rating', () async {
      final trailId = await helper.insertTrail(createTrail());

      await expectLater(
        helper.insertHike(createHike(trailId: trailId, rating: 6)),
        throwsA(isA<DatabaseException>()),
      );

      expect(await helper.getHikes(), isEmpty);
    });
  });
}
