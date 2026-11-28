import 'package:flutter/material.dart';

import '../repositories/information_repository.dart';
import '../../statistics/providers/information_stats_provider.dart';
import '../models/information.dart';

class InformationFilter {
  final String searchQuery;
  final Set<InformationType> types;
  final Set<ClaimStatus> claimStatuses;

  const InformationFilter({
    this.searchQuery = '',
    this.types = const {},
    this.claimStatuses = const {},
  });

  bool get isActive =>
      searchQuery.isNotEmpty || types.isNotEmpty || claimStatuses.isNotEmpty;

  InformationFilter copyWith({
    String? searchQuery,
    Set<InformationType>? types,
    Set<ClaimStatus>? claimStatuses,
  }) {
    return InformationFilter(
      searchQuery: searchQuery ?? this.searchQuery,
      types: types ?? this.types,
      claimStatuses: claimStatuses ?? this.claimStatuses,
    );
  }
}

class InformationProvider with ChangeNotifier {
  late final List<Information> _information;
  final InformationStatsProvider _statsProvider;
  InformationFilter _filter = const InformationFilter();
  bool _initialized = false;

  InformationProvider(this._statsProvider) {
    _initialize();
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
  bool get advancedFiltersOn =>
      _filter.searchQuery.isNotEmpty ||
      _filter.claimStatuses.isNotEmpty ||
      _filter.types.length > 1;

  List<Information> get filteredInformation {
    if (!_initialized) return [];

    return _information.where((info) {
      if (_filter.searchQuery.isNotEmpty) {
        final query = _filter.searchQuery.toLowerCase();

        if (!info.title.toLowerCase().contains(query) &&
            !info.content.toLowerCase().contains(query)) {
          return false;
        }
      }

      if (_filter.types.isNotEmpty && !_filter.types.contains(info.type)) {
        return false;
      }

      if (_filter.claimStatuses.isNotEmpty &&
          (info.claimStatus == null ||
              !_filter.claimStatuses.contains(info.claimStatus))) {
        return false;
      }

      return true;
    }).toList();
  }

  Future<void> _initialize() async {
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

  void updateFilter(InformationFilter filter) {
    _filter = filter;
    notifyListeners();
  }

  void clearFilter() {
    _filter = const InformationFilter();
    notifyListeners();
  }
}
