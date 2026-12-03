import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

typedef ColumnNames = ({
  String id,
  String title,
  String content,
  String type,
  String claimStatus,
  String createdAt,
  String updatedAt,
});

class DatabaseService {
  DatabaseService._();

  static late Database _db;
  static const _dbName = 'recall_data.db';
  static const _dbVersion = 1;

  static const tableName = 'information';
  static const ColumnNames colNames = (
    id: 'id',
    title: 'title',
    content: 'content',
    type: 'type',
    claimStatus: 'claim_status',
    createdAt: 'created_at',
    updatedAt: 'updated_at',
  );

  static Database get db => _db;
  static Future<String> get dbPath async {
    final dbDirectory = await getDatabasesPath();
    return '$dbDirectory/$_dbName';
  }

  static Future<void> init() async {
    _db = await openDatabase(
      _dbName,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE information (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            content TEXT NOT NULL,
            type INTEGER NOT NULL,
            claim_status TEXT,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');
      },
    );
  }

  static Future<bool> isValidDatabase(File dbFile) async {
    if (!dbFile.existsSync() || dbFile.lengthSync() == 0) return false;

    Database? tempDb;

    try {
      tempDb = await openDatabase(
        dbFile.path,
        readOnly: true,
      );

      final integrityCheck = await tempDb.rawQuery('PRAGMA integrity_check');

      if (integrityCheck.length != 1 ||
          integrityCheck.first.values.first != 'ok') {
        return false;
      }

      final tables = await tempDb.rawQuery(
        '''
      SELECT name
      FROM sqlite_master
      WHERE type = 'table'
        AND name = ?
      ''',
        [tableName],
      );
      if (tables.isEmpty) return false;

      final columns = await tempDb.rawQuery('PRAGMA table_info($tableName)');
      final columnNames = columns
          .map((column) => column['name'] as String)
          .toSet();

      return columnNames.containsAll([
        colNames.id,
        colNames.title,
        colNames.content,
        colNames.type,
        colNames.claimStatus,
        colNames.createdAt,
        colNames.updatedAt,
      ]);
    } catch (e) {
      debugPrint('Database validation failed: $e');
      return false;
    } finally {
      await tempDb?.close();
    }
  }

  /// Replaces the current db file with given db file.
  ///
  /// Returns `null` on success, otherwise, it can return follow error codes:
  /// - **invalid-database**: When the given database file is invalid.
  /// - **replacement-error**: When an error occurs while copying.
  static Future<String?> replaceDatabase(File newDbFile) async {
    if (!(await isValidDatabase(newDbFile))) {
      return 'invalid-database';
    }

    await _db.close();

    try {
      await newDbFile.copy(await dbPath);
      return null;
    } catch (e) {
      debugPrint(
        'An exception occured while replacing db file: ${e.toString()}',
      );
      return 'replacement-error';
    } finally {
      _db = await openDatabase(_dbName);
    }
  }

  /// Attempts to merge the information stored in the given database
  /// with the information stored in current/active database.
  ///
  /// If there are conflicting records, following conflict resolution strategy is used:
  /// - If both `id` and `createdAt` are same, then it is considered same record and if
  /// the backup record's `updatedAt` is newer than current record's `updatedAt`, the current
  /// record is updated/replaced with the backup one.
  /// - If `id` are same but `createdAt` are different, they are considered different records
  /// and the backup record is inserted into main database with new id.
  ///
  /// On success it returns `null`. Otherwise it returns an error code:
  /// - **invalid-database**: When the given database is not valid/corrupted.
  /// - **unknown-error**: When an unexpected error occurs.
  static Future<String?> mergeDatabase(File dbFile) async {
    if (!(await isValidDatabase(dbFile))) {
      return 'invalid-database';
    }

    await db.execute('ATTACH DATABASE ? AS backup_db', [dbFile.path]);

    try {
      await db.transaction((t) async {
        final conflicts = await t.rawQuery(
          '''
          SELECT backup.*
          FROM backup_db.$tableName AS backup
          INNER JOIN $tableName as local
            ON backup.${colNames.id} = local.${colNames.id}
          WHERE backup.${colNames.createdAt} != local.${colNames.createdAt}
          ''',
        );

        for (final record in conflicts) {
          record[colNames.id] = const Uuid().v4();
          await t.insert(
            tableName,
            record,
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        }

        await t.execute('''
          INSERT INTO $tableName (
            ${colNames.id},
            ${colNames.title},
            ${colNames.content},
            ${colNames.type},
            ${colNames.claimStatus},
            ${colNames.createdAt},
            ${colNames.updatedAt}
          ) 
          SELECT 
            ${colNames.id},
            ${colNames.title},
            ${colNames.content},
            ${colNames.type},
            ${colNames.claimStatus},
            ${colNames.createdAt},
            ${colNames.updatedAt}
          FROM backup_db.$tableName
          WHERE 1
          ON CONFLICT(${colNames.id}) DO UPDATE SET
            ${colNames.title} = excluded.${colNames.title},
            ${colNames.content} = excluded.${colNames.content},
            ${colNames.type} = excluded.${colNames.type},
            ${colNames.claimStatus} = excluded.${colNames.claimStatus},
            ${colNames.createdAt} = excluded.${colNames.createdAt},
            ${colNames.updatedAt} = excluded.${colNames.updatedAt}
          WHERE 
            excluded.${colNames.createdAt} = $tableName.${colNames.createdAt}
            and excluded.${colNames.updatedAt} > $tableName.${colNames.updatedAt}
        ''');
      });

      return null;
    } catch (e) {
      debugPrint('Merge database failed with error: ${e.toString()}');
      return 'unknown-error';
    } finally {
      await db.execute('DETACH DATABASE backup_db');
    }
  }
}
