import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:sqflite/sqflite.dart';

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

  /// Replaces the current db file with given db file.
  static Future<bool> replaceDatabase(File newDbFile) async {
    await _db.close();

    try {
      await newDbFile.copy(await dbPath);
      return true;
    } catch (e) {
      debugPrint(
        'An exception occured while replacing db file: ${e.toString()}',
      );
      return false;
    } finally {
      _db = await openDatabase(_dbName);
    }
  }
}
