import '../models/information.dart';
import '../services/database_service.dart';

enum InformationSortOrder { newestFirst, oldestFirst }

class InformationQuery {
  static const _unset = Object();

  final String? searchQuery;
  final Set<InformationType>? types;
  final Set<ClaimStatus>? claimStatuses;
  final InformationSortOrder sortOrder;
  final int page;
  final int pageSize;

  const InformationQuery({
    this.searchQuery,
    this.types,
    this.claimStatuses,
    this.page = 1,
    this.pageSize = 20,
    this.sortOrder = InformationSortOrder.newestFirst,
  });

  InformationQuery copyWith({
    Object? searchQuery = _unset,
    Object? types = _unset,
    Object? claimStatuses = _unset,
    InformationSortOrder? sortOrder,
    int? page,
    int? pageSize,
  }) {
    return InformationQuery(
      searchQuery: searchQuery == _unset
          ? this.searchQuery
          : searchQuery as String?,
      types: types == _unset ? this.types : types as Set<InformationType>?,
      claimStatuses: claimStatuses == _unset
          ? this.claimStatuses
          : claimStatuses as Set<ClaimStatus>?,
      sortOrder: sortOrder ?? this.sortOrder,
      page: page ?? this.page,
      pageSize: pageSize ?? this.pageSize,
    );
  }
}

class InformationGetResult {
  final bool hasMore;
  final List<Information> infoList;

  const InformationGetResult({
    required this.hasMore,
    required this.infoList,
  });
}

class InformationStatsResult {
  final int facts;
  final int tips;
  final int notes;
  final int claims;

  // Stats for claim statuses
  final int unreviewed;
  final int verified;
  final int disputed;
  final int incorrect;

  const InformationStatsResult({
    required this.facts,
    required this.tips,
    required this.claims,
    required this.notes,
    required this.unreviewed,
    required this.verified,
    required this.disputed,
    required this.incorrect,
  });
}

class InformationRepository {
  InformationRepository._();

  static Map<String, Object?> _toDbMap(Information info) {
    final cols = DatabaseService.colNames;
    return {
      cols.id: info.id,
      cols.title: info.title,
      cols.content: info.content,
      cols.type: info.type.index,
      cols.claimStatus: info.claimStatus?.name,
      cols.createdAt: info.createdAt.millisecondsSinceEpoch,
      cols.updatedAt: info.updatedAt.millisecondsSinceEpoch,
    };
  }

  static Information _fromDbMap(Map<String, Object?> mp) {
    final cols = DatabaseService.colNames;

    final statusName = mp[cols.claimStatus] as String?;
    final claimStatus = statusName == null
        ? null
        : ClaimStatus.values.byName(statusName);

    return Information(
      id: mp[cols.id] as String,
      title: mp[cols.title] as String,
      content: mp[cols.content] as String,
      type: InformationType.values[mp[cols.type] as int],
      claimStatus: claimStatus,
      createdAt: DateTime.fromMillisecondsSinceEpoch(mp[cols.createdAt] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(mp[cols.updatedAt] as int),
    );
  }

  static Future<void> saveInformation(Information info) async {
    final db = DatabaseService.db;
    await db.insert(DatabaseService.tableName, _toDbMap(info));
  }

  static Future<void> updateInformation(Information updatedInfo) async {
    final db = DatabaseService.db;
    final colId = DatabaseService.colNames.id;

    await db.update(
      DatabaseService.tableName,
      _toDbMap(updatedInfo),
      where: '$colId = ?',
      whereArgs: [updatedInfo.id],
    );
  }

  static Future<InformationGetResult> get(InformationQuery query) async {
    if (query.page < 1 || query.pageSize < 1) {
      throw ArgumentError(
        'The page number and page size should be greater than 0',
      );
    }

    final db = DatabaseService.db;
    final colNames = DatabaseService.colNames;
    final conditions = <String>[];
    final args = [];

    if (query.searchQuery != null) {
      final escaped = query.searchQuery!
          .trim()
          .replaceAll(r'\', r'\\')
          .replaceAll('%', r'\%')
          .replaceAll('_', r'\_');

      if (escaped.isNotEmpty) {
        conditions.add("LOWER(${colNames.title}) LIKE ? ESCAPE '\\'");
        args.add('%${escaped.toLowerCase()}%');
      }
    }

    if (query.types != null && query.types!.isNotEmpty) {
      final types = query.types!;
      conditions.add(
        "${colNames.type} IN (${List.filled(types.length, '?').join(', ')})",
      );
      args.addAll(types.map((type) => type.index));
    }

    if (query.claimStatuses != null && query.claimStatuses!.isNotEmpty) {
      final statuses = query.claimStatuses!;
      conditions.add(
        "${colNames.claimStatus} IN (${List.filled(statuses.length, '?').join(', ')})",
      );
      args.addAll(statuses.map((status) => status.name));
    }

    final where = conditions.isEmpty ? null : conditions.join(' AND ');

    final direction = switch (query.sortOrder) {
      InformationSortOrder.newestFirst => 'DESC',
      InformationSortOrder.oldestFirst => 'ASC',
    };

    final orderBy =
        "${colNames.createdAt} $direction, ${colNames.id} $direction";

    final rows = await db.query(
      DatabaseService.tableName,
      where: where,
      whereArgs: args,
      orderBy: orderBy,
      limit: query.pageSize + 1,
      offset: (query.page - 1) * query.pageSize,
    );

    final hasMore = rows.length > query.pageSize;
    final infoList = rows.map((row) => _fromDbMap(row)).toList();
    if (hasMore) {
      infoList.removeLast();
    }

    return InformationGetResult(infoList: infoList, hasMore: hasMore);
  }

  static Future<InformationGetResult> getRecentlyAdded({int limit = 5}) async {
    final db = DatabaseService.db;
    final colCreatedAt = DatabaseService.colNames.createdAt;
    final now = DateTime.now();
    final threshold = now.millisecondsSinceEpoch - 86400000; // 24 hours before

    final rows = await db.query(
      DatabaseService.tableName,
      where: '$colCreatedAt >= ?',
      whereArgs: [threshold],
      orderBy: '$colCreatedAt DESC, ${DatabaseService.colNames.id} DESC',
      limit: limit + 1,
    );

    final infoList = rows.map((row) => _fromDbMap(row)).toList();
    final hasMore = infoList.length > limit;
    if (hasMore) {
      infoList.removeLast();
    }

    return InformationGetResult(hasMore: hasMore, infoList: infoList);
  }

  static Future<void> deleteInformation(String id) async {
    final db = DatabaseService.db;
    final colId = DatabaseService.colNames.id;

    await db.delete(
      DatabaseService.tableName,
      where: '$colId = ?',
      whereArgs: [id],
    );
  }

  static Future<InformationStatsResult> getInformationStats() async {
    final db = DatabaseService.db;
    final colNames = DatabaseService.colNames;

    final typeCntsQuery = List.generate(
      InformationType.values.length,
      (i) =>
          "COUNT(CASE WHEN ${colNames.type} = $i THEN 1 END) AS ${InformationType.values[i].name}",
    ).join(', ');

    final claimCntsQuery = ClaimStatus.values
        .map(
          (status) =>
              "COUNT(CASE WHEN ${colNames.claimStatus} = '${status.name}' THEN 1 END) AS ${status.name}",
        )
        .join(', ');

    final row = await db.rawQuery(
      '''
      SELECT
        $typeCntsQuery,
        $claimCntsQuery
      FROM ${DatabaseService.tableName}
      ''',
    );

    final counts = row.first;

    return InformationStatsResult(
      facts: counts[InformationType.fact.name] as int,
      tips: counts[InformationType.tip.name] as int,
      claims: counts[InformationType.claim.name] as int,
      notes: counts[InformationType.note.name] as int,
      unreviewed: counts[ClaimStatus.unreviewed.name] as int,
      verified: counts[ClaimStatus.verified.name] as int,
      disputed: counts[ClaimStatus.disputed.name] as int,
      incorrect: counts[ClaimStatus.incorrect.name] as int,
    );
  }
}
