import 'package:flutter/material.dart';
// ignore: depend_on_referenced_packages
import 'package:collection/collection.dart';

import '../repositories/information_repository.dart';
import '../../statistics/providers/information_stats_provider.dart';
import '../models/information.dart';

enum InformationSortOrder {
  newestFirst,
  oldestFirst,
}

class InformationFilter {
  static const _setEquality = SetEquality();

  final String searchQuery;
  final Set<InformationType> types;
  final Set<ClaimStatus> claimStatuses;
  final InformationSortOrder sortOrder;

  const InformationFilter({
    this.searchQuery = '',
    this.types = const {},
    this.claimStatuses = const {},
    this.sortOrder = InformationSortOrder.oldestFirst,
  });

  bool get isActive =>
      searchQuery.isNotEmpty ||
      types.isNotEmpty ||
      claimStatuses.isNotEmpty ||
      sortOrder != InformationSortOrder.oldestFirst;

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
  late List<Information> _information;
  List<Information>? _filteredInformation;
  final InformationStatsProvider _statsProvider;
  InformationFilter _filter = const InformationFilter();
  bool _initialized = false;

  InformationProvider(this._statsProvider) {
    initialize();
  }

  List<Information> get informationList =>
      !_initialized ? [] : List.unmodifiable(_information);
  List<Information> get recentlyAddedList {
    if (!_initialized) return [];

    final now = DateTime.now();

    final copyList = _information.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return copyList
        .where(
          (info) => now.difference(info.createdAt) <= const Duration(hours: 24),
        )
        .take(5)
        .toList();
  }

  InformationFilter get filter => _filter;
  bool get isInitialized => _initialized;
  bool get isFilterActive => _filter.isActive;

  List<Information> get filteredInformation {
    if (!_initialized) return [];
    return _filteredInformation ?? _information;
  }

  Future<void> initialize() async {
    _information = await InformationRepository.getAll();
    _statsProvider.initialize(_information);
    _initialized = true;
    notifyListeners();
  }

  Information? getInfo(String id) {
    final idx = _information.indexWhere((info) => info.id == id);
    return idx == -1 ? null : _information[idx];
  }

  Future<bool> addInformation(Information info) async {
    if (_information.any((item) => item.id == info.id)) return false;

    _information.add(info);
    _statsProvider.onInformationAdded(info);
    await InformationRepository.saveInformation(info);
    notifyListeners();

    return true;
  }

  Future<bool> updateInformation(Information updatedInfo) async {
    final idx = _information.indexWhere(
      (info) => info.id == updatedInfo.id,
    );
    if (idx == -1) return false;

    final oldInfo = _information[idx];
    _information[idx] = updatedInfo;
    _statsProvider.onInformationUpdated(oldInfo, updatedInfo);
    await InformationRepository.updateInformation(updatedInfo);
    notifyListeners();

    return true;
  }

  Future<bool> deleteInformation(String id) async {
    final idx = _information.indexWhere((info) => info.id == id);
    if (idx == -1) return false;

    final info = _information.removeAt(idx);
    _statsProvider.onInformationDeleted(info);
    await InformationRepository.deleteInformation(id);
    notifyListeners();

    return true;
  }

  void _updateFilteredInfo() {
    _filteredInformation = _information.where((info) {
      if (_filter.searchQuery.isNotEmpty) {
        final query = _filter.searchQuery.toLowerCase();

        if (!info.title.toLowerCase().contains(query)) {
          return false;
        }
      }

      if (_filter.types.isNotEmpty && !_filter.types.contains(info.type)) {
        return false;
      }

      if (_filter.claimStatuses.isNotEmpty &&
          (info.claimStatus != null &&
              !_filter.claimStatuses.contains(info.claimStatus))) {
        return false;
      }

      return true;
    }).toList();

    _filteredInformation = _filteredInformation!.sorted(
      (a, b) => switch (_filter.sortOrder) {
        InformationSortOrder.newestFirst => b.createdAt.compareTo(a.createdAt),
        InformationSortOrder.oldestFirst => a.createdAt.compareTo(b.createdAt),
      },
    );
  }

  void updateFilter(InformationFilter filter) {
    if (_filter == filter) return;

    _filter = filter;
    _updateFilteredInfo();
    notifyListeners();
  }

  void updateSearchQuery(String query) {
    if (_filter.searchQuery == query) return;
    _filter = _filter.copyWith(searchQuery: query);
    _updateFilteredInfo();
    notifyListeners();
  }

  void clearFilter() {
    _filter = const InformationFilter();
    _filteredInformation = null;
    notifyListeners();
  }
}
