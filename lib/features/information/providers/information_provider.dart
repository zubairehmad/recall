import 'package:flutter/material.dart';
// ignore: depend_on_referenced_packages
import 'package:collection/collection.dart';

import '../repositories/information_repository.dart';
import '../../statistics/providers/information_stats_provider.dart';
import '../models/information.dart';

export '../repositories/information_repository.dart' show InformationSortOrder;

class InformationFilter {
  static const _setEquality = SetEquality();
  static const defaultSortOrder = InformationSortOrder.newestFirst;

  final String searchQuery;
  final Set<InformationType> types;
  final Set<ClaimStatus> claimStatuses;
  final InformationSortOrder sortOrder;

  const InformationFilter({
    this.searchQuery = '',
    this.types = const {},
    this.claimStatuses = const {},
    this.sortOrder = defaultSortOrder,
  });

  bool get isActive =>
      searchQuery.isNotEmpty ||
      types.isNotEmpty ||
      claimStatuses.isNotEmpty ||
      sortOrder != defaultSortOrder;

  InformationFilter copyWith({
    String? searchQuery,
    Set<InformationType>? types,
    Set<ClaimStatus>? claimStatuses,
    InformationSortOrder? sortOrder,
  }) {
    return InformationFilter(
      searchQuery: searchQuery ?? this.searchQuery,
      types: types ?? this.types,
      claimStatuses: claimStatuses ?? this.claimStatuses,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  InformationQuery toQuery({required int page}) {
    return InformationQuery(
      searchQuery: searchQuery,
      types: types,
      claimStatuses: claimStatuses,
      sortOrder: sortOrder,
      page: page,
      pageSize: InformationProvider.pageSize,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is InformationFilter &&
            other.searchQuery == searchQuery &&
            _setEquality.equals(other.types, types) &&
            _setEquality.equals(other.claimStatuses, claimStatuses) &&
            other.sortOrder == sortOrder);
  }

  @override
  int get hashCode => Object.hash(
    searchQuery,
    _setEquality.hash(types),
    _setEquality.hash(claimStatuses),
    sortOrder,
  );
}

class InformationProvider with ChangeNotifier {
  static const int pageSize = 10;
  static const int maxRecentListLen = 3;

  final InformationStatsProvider _statsProvider;
  InformationFilter _filter = const InformationFilter();
  List<Information> _information = [];
  List<Information> _recentlyAdded = [];
  bool _initialized = false;
  bool _hasMore = false;
  int _pageNo = 1;
  int _reqId = 0;
  int _reqIdRecency = 0;

  InformationProvider(this._statsProvider) {
    initialize();
  }

  List<Information> get informationList => List.unmodifiable(_information);
  List<Information> get recentlyAddedList => List.unmodifiable(_recentlyAdded);

  InformationFilter get filter => _filter;
  bool get isInitialized => _initialized;
  bool get isFilterActive => _filter.isActive;
  int get pageNo => _pageNo;
  bool get canGoNextPage => _hasMore;

  Future<void> _loadInfo(
    InformationQuery query,
    int reqId,
  ) async {
    final res = await InformationRepository.get(query);

    if (reqId != _reqId) return;

    _information = res.infoList;
    _hasMore = res.hasMore;
  }

  Future<void> _refreshRecencyList(int reqId) async {
    final res = await InformationRepository.getRecentlyAdded(
      limit: maxRecentListLen,
    );

    if (_reqIdRecency != reqId) return;

    _recentlyAdded = res.infoList;
  }

  Future<void> initialize({bool preserveFilters = false}) async {
    if (!preserveFilters) {
      _filter = const InformationFilter();
    }

    ++_reqId;
    ++_reqIdRecency;
    _pageNo = 1;

    final (_, _, statsRes) = await (
      _loadInfo(_filter.toQuery(page: _pageNo), _reqId),
      _refreshRecencyList(_reqIdRecency),
      InformationRepository.getInformationStats(),
    ).wait;

    _statsProvider.initialize(statsRes);
    _initialized = true;
    notifyListeners();
  }

  Information? getInfo(String id) {
    final idx = _information.indexWhere((info) => info.id == id);
    return idx == -1 ? null : _information[idx];
  }

  Future<bool> addInformation(Information info) async {
    if (_information.any((item) => item.id == info.id)) return false;

    _statsProvider.onInformationAdded(info);
    await InformationRepository.saveInformation(info);

    ++_reqIdRecency;
    _recentlyAdded.insert(0, info);
    if (_recentlyAdded.length > maxRecentListLen) {
      _recentlyAdded.removeLast();
    }

    ++_reqId;
    await _loadInfo(_filter.toQuery(page: _pageNo), _reqId);
    notifyListeners();

    return true;
  }

  Future<bool> updateInformation(Information updatedInfo) async {
    final idx = _information.indexWhere(
      (info) => info.id == updatedInfo.id,
    );
    if (idx == -1) return false;

    _statsProvider.onInformationUpdated(_information[idx], updatedInfo);
    await InformationRepository.updateInformation(updatedInfo);

    final rIdx = _recentlyAdded.indexWhere(
      (info) => info.id == updatedInfo.id,
    );

    if (rIdx != -1) {
      // So that the selector correctly selects updated list
      _recentlyAdded = [
        ..._recentlyAdded.sublist(0, rIdx),
        updatedInfo,
        ..._recentlyAdded.sublist(rIdx + 1),
      ];
    }

    ++_reqId;
    await _loadInfo(_filter.toQuery(page: _pageNo), _reqId);
    notifyListeners();

    return true;
  }

  Future<bool> deleteInformation(String id) async {
    final idx = _information.indexWhere((info) => info.id == id);
    if (idx == -1) return false;

    _statsProvider.onInformationDeleted(_information[idx]);
    await InformationRepository.deleteInformation(id);
    if (_information.length == 1 && _pageNo > 1) {
      --_pageNo;
    }

    ++_reqId;
    ++_reqIdRecency;

    await Future.wait([
      _loadInfo(_filter.toQuery(page: _pageNo), _reqId),
      _refreshRecencyList(_reqIdRecency),
    ]);

    notifyListeners();

    return true;
  }

  Future<void> _goToPage(int pageNo) async {
    ++_reqId;
    _pageNo = pageNo;
    await _loadInfo(_filter.toQuery(page: pageNo), _reqId);
    notifyListeners();
  }

  Future<void> goNextPage() async {
    if (!canGoNextPage) return;
    await _goToPage(_pageNo + 1);
  }

  Future<void> goPrevPage() async {
    if (_pageNo == 1) return;
    await _goToPage(_pageNo - 1);
  }

  Future<void> updateFilter(InformationFilter filter) async {
    if (_filter == filter) return;

    ++_reqId;
    _pageNo = 1;
    _filter = filter;

    await _loadInfo(_filter.toQuery(page: _pageNo), _reqId);
    notifyListeners();
  }

  Future<void> updateSearchQuery(String query) async {
    if (_filter.searchQuery == query) return;

    final newFilter = _filter.copyWith(searchQuery: query);
    await updateFilter(newFilter);
  }

  Future<void> clearFilter() async {
    ++_reqId;
    _pageNo = 1;
    _filter = const InformationFilter();

    await _loadInfo(
      _filter.toQuery(page: _pageNo),
      _reqId,
    );
    notifyListeners();
  }
}
