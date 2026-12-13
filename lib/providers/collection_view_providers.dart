import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../controllers/collection_controller.dart';

/// Riverpod 3 `Notifier`: the filter chosen on My Cairo Collection.
///
/// Shared UI state, so it survives leaving and re-opening the page. Local,
/// temporary state (like a bottom-sheet's busy flag) stays in `setState`.
class CollectionFilterNotifier extends Notifier<CollectionFilter> {
  @override
  CollectionFilter build() => CollectionFilter.all;

  void select(CollectionFilter filter) => state = filter;
}

/// Riverpod 3 `Notifier`: the sort order chosen on My Cairo Collection.
class CollectionSortNotifier extends Notifier<CollectionSort> {
  @override
  CollectionSort build() => CollectionSort.mapOrder;

  void select(CollectionSort sort) => state = sort;
}

final collectionFilterProvider =
    NotifierProvider<CollectionFilterNotifier, CollectionFilter>(
      CollectionFilterNotifier.new,
    );

final collectionSortProvider =
    NotifierProvider<CollectionSortNotifier, CollectionSort>(
      CollectionSortNotifier.new,
    );
