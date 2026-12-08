import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/food_grocery_remote_datasource.dart';
import '../../data/models/food_grocery_delivery_address.dart';
import '../../data/models/grocery_store.dart';
import 'food_grocery_delivery_provider.dart';

final groceryStoreListLoadingProvider = StateProvider<bool>((ref) => false);
final groceryStoreListLoadingMoreProvider = StateProvider<bool>((ref) => false);
final groceryStoreListHasMoreProvider = StateProvider<bool>((ref) => false);
final groceryStoreListTotalProvider = StateProvider<int>((ref) => 0);
final groceryStoreListErrorProvider = StateProvider<String?>((ref) => null);

final groceryStoreListProvider =
    StateNotifierProvider<GroceryStoreListNotifier, List<GroceryStore>>(
  (ref) => GroceryStoreListNotifier(ref),
);

class GroceryStoreListNotifier extends StateNotifier<List<GroceryStore>> {
  GroceryStoreListNotifier(this._ref) : super(const []) {
    Future.microtask(() => refreshStores());
    _listenToDeliveryAddress();
  }

  final Ref _ref;
  bool _isFetching = false;
  bool _isLoadingMore = false;
  int _requestSeq = 0;
  int _page = 1;
  int _limit = 15;
  bool _hasMore = false;
  String? _lastSearch;
  String? _lastCategory;
  String? _lastSort;
  double? _lastMinRating;
  bool? _lastFreeDelivery;
  bool? _lastHasOffers;
  bool? _lastOpenNow;
  int? _lastMaxMinutes;
  double? _lastMaxMinimumOrder;
  ProviderSubscription? _sub;

  void _listenToDeliveryAddress() {
    _sub = _ref.listen<FoodGroceryDeliveryState>(
      foodGroceryDeliveryProvider,
      (previous, next) {
        final prevLat = previous?.selectedAddress?.latitude;
        final prevLng = previous?.selectedAddress?.longitude;
        final nextLat = next.selectedAddress?.latitude;
        final nextLng = next.selectedAddress?.longitude;
        if (prevLat != nextLat || prevLng != nextLng) {
          refreshStores(
            search: _lastSearch,
            category: _lastCategory,
            sort: _lastSort,
            minRating: _lastMinRating,
            freeDelivery: _lastFreeDelivery,
            hasOffers: _lastHasOffers,
            openNow: _lastOpenNow,
            maxMinutes: _lastMaxMinutes,
            maxMinimumOrder: _lastMaxMinimumOrder,
            limit: _limit,
          );
        }
      },
    );
  }

  @override
  void dispose() {
    _sub?.close();
    super.dispose();
  }

  Future<void> refreshStores({
    String? search,
    String? category,
    String? sort,
    double? minRating,
    bool? freeDelivery,
    bool? hasOffers,
    bool? openNow,
    int? maxMinutes,
    double? maxMinimumOrder,
    int limit = 15,
  }) async {
    _lastSearch = search;
    _lastCategory = category;
    _lastSort = sort;
    _lastMinRating = minRating;
    _lastFreeDelivery = freeDelivery;
    _lastHasOffers = hasOffers;
    _lastOpenNow = openNow;
    _lastMaxMinutes = maxMinutes;
    _lastMaxMinimumOrder = maxMinimumOrder;
    _limit = limit;
    _page = 1;
    final reqId = ++_requestSeq;

    _isFetching = true;
    _ref.read(groceryStoreListLoadingProvider.notifier).state = true;
    _ref.read(groceryStoreListErrorProvider.notifier).state = null;

    try {
      final delivery = _ref.read(foodGroceryDeliveryProvider);
      final selected = delivery.selectedAddress;
      final lat = selected?.latitude;
      final lng = selected?.longitude;
      final ds = _ref.read(foodGroceryRemoteDatasourceProvider);
      final res = await ds.getStoresPaginated(
        search: search,
        category: category,
        sort: sort,
        lat: lat,
        lng: lng,
        minRating: minRating,
        freeDelivery: freeDelivery,
        hasOffers: hasOffers,
        openNow: openNow,
        maxMinutes: maxMinutes,
        maxMinimumOrder: maxMinimumOrder,
        page: 1,
        limit: limit,
      );
      if (mounted && reqId == _requestSeq) {
        state = res.items;
        _hasMore = res.hasMore;
        _ref.read(groceryStoreListHasMoreProvider.notifier).state = res.hasMore;
        _ref.read(groceryStoreListTotalProvider.notifier).state = res.total;
      }
    } catch (e) {
      if (mounted && reqId == _requestSeq) {
        _ref.read(groceryStoreListErrorProvider.notifier).state =
            'Unable to load grocery stores. Pull down or tap Retry.';
      }
    } finally {
      if (reqId == _requestSeq) {
        _isFetching = false;
        if (mounted) {
          _ref.read(groceryStoreListLoadingProvider.notifier).state = false;
        }
      }
    }
  }

  Future<void> loadMoreStores() async {
    if (_isFetching || _isLoadingMore || !_hasMore) return;
    _isLoadingMore = true;
    _ref.read(groceryStoreListLoadingMoreProvider.notifier).state = true;

    try {
      final nextPage = _page + 1;
      final delivery = _ref.read(foodGroceryDeliveryProvider);
      final selected = delivery.selectedAddress;
      final ds = _ref.read(foodGroceryRemoteDatasourceProvider);
      final res = await ds.getStoresPaginated(
        search: _lastSearch,
        category: _lastCategory,
        sort: _lastSort,
        lat: selected?.latitude,
        lng: selected?.longitude,
        minRating: _lastMinRating,
        freeDelivery: _lastFreeDelivery,
        hasOffers: _lastHasOffers,
        openNow: _lastOpenNow,
        maxMinutes: _lastMaxMinutes,
        maxMinimumOrder: _lastMaxMinimumOrder,
        page: nextPage,
        limit: _limit,
      );
      if (mounted) {
        _page = nextPage;
        final existingIds = state.map((s) => s.id).toSet();
        final nextItems = [
          ...state,
          ...res.items.where((s) => !existingIds.contains(s.id)),
        ];
        state = nextItems;
        _hasMore = res.hasMore;
        _ref.read(groceryStoreListHasMoreProvider.notifier).state = res.hasMore;
        _ref.read(groceryStoreListTotalProvider.notifier).state = res.total;
      }
    } catch (_) {
      // Keep already loaded items on transient load-more failure
    } finally {
      _isLoadingMore = false;
      if (mounted) {
        _ref.read(groceryStoreListLoadingMoreProvider.notifier).state = false;
      }
    }
  }

  Future<void> toggleFavourite(String storeId) async {
    final previous = state;
    state = [
      for (final store in state)
        if (store.id == storeId)
          store.copyWith(isFavourite: !store.isFavourite)
        else
          store,
    ];

    try {
      final ds = _ref.read(foodGroceryRemoteDatasourceProvider);
      await ds.toggleFavourite(storeId);
    } catch (_) {
      if (mounted) {
        state = previous;
      }
    }
  }
}
