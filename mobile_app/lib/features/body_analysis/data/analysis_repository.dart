import 'dart:convert';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import 'analysis_api.dart';
import 'analysis_dto.dart';
import 'analysis_record.dart';

abstract class AnalysisRepository {
  Future<void> initialize();
  Future<AnalysisRecord> analyze({
    required String imagePath,
    required double heightCm,
    required double weightKg,
    required String gender,
    required int age,
    required String activity,
    required String goal,
    required String language,
  });
  Future<List<AnalysisRecord>> getHistory();
  Future<void> deleteRecord(String id);
  Future<void> deleteAll();
}

class LocalAnalysisRepository implements AnalysisRepository {
  final AnalysisApi api;
  Database? _database;
  final Uuid _uuid = const Uuid();

  LocalAnalysisRepository({AnalysisApi? api}) : api = api ?? AnalysisApi();

  @override
  Future<void> initialize() async {
    await database;
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    final databasePath = await getDatabasesPath();
    _database = await openDatabase(
      join(databasePath, 'body_analysis_history.db'),
      version: 3,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE analyses (
            id TEXT PRIMARY KEY,
            created_at TEXT NOT NULL,
            bfp REAL NOT NULL,
            fat_mass_kg REAL NOT NULL,
            lean_mass_kg REAL NOT NULL,
            waist_cm REAL NOT NULL,
            hip_cm REAL NOT NULL,
            neck_cm REAL NOT NULL,
            physique_type TEXT NOT NULL,
            visual_observations TEXT NOT NULL,
            macros_json TEXT NOT NULL,
            meal_plan TEXT NOT NULL,
            workout_plan TEXT,
            annotated_image TEXT NOT NULL
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            "ALTER TABLE analyses ADD COLUMN physique_type TEXT NOT NULL DEFAULT 'Normal'",
          );
          await db.execute(
            "ALTER TABLE analyses ADD COLUMN visual_observations TEXT NOT NULL DEFAULT ''",
          );
        }
        if (oldVersion < 3) {
          await db.execute('ALTER TABLE analyses ADD COLUMN workout_plan TEXT');
        }
      },
    );
    return _database!;
  }

  @override
  Future<AnalysisRecord> analyze({
    required String imagePath,
    required double heightCm,
    required double weightKg,
    required String gender,
    required int age,
    required String activity,
    required String goal,
    required String language,
  }) async {
    final dto = await api.analyze(
      imagePath: imagePath,
      heightCm: heightCm,
      weightKg: weightKg,
      gender: gender,
      age: age,
      activity: activity,
      goal: goal,
      language: language,
    );
    final record = dto.toRecord(_uuid.v4());
    await _save(record);
    return record;
  }

  Future<void> _save(AnalysisRecord record) async {
    final db = await database;
    await db.insert('analyses', {
      'id': record.id,
      'created_at': record.createdAt.toIso8601String(),
      'bfp': record.bfp,
      'fat_mass_kg': record.fatMassKg,
      'lean_mass_kg': record.leanMassKg,
      'waist_cm': record.waistCm,
      'hip_cm': record.hipCm,
      'neck_cm': record.neckCm,
      'physique_type': record.physiqueType,
      'visual_observations': record.visualObservations,
      'macros_json': jsonEncode(record.macros),
      'meal_plan': record.mealPlan,
      'workout_plan': record.workoutPlan,
      'annotated_image': record.annotatedImageBase64,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<List<AnalysisRecord>> getHistory() async {
    final db = await database;
    final rows = await db.query('analyses', orderBy: 'created_at DESC');
    return rows
        .map((row) => AnalysisDto.recordFromDatabase(row))
        .toList(growable: false);
  }

  @override
  Future<void> deleteRecord(String id) async {
    final db = await database;
    await db.delete('analyses', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> deleteAll() async {
    final db = await database;
    await db.delete('analyses');
  }
}
