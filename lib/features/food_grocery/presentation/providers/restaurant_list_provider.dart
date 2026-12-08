import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/food_grocery_remote_datasource.dart';
import '../../data/models/food_grocery_delivery_address.dart';
import '../../data/models/food_restaurant.dart';
import 'food_grocery_delivery_provider.dart';

final restaurantListLoadingProvider = StateProvider<bool>((ref) => false);
final restaurantListLoadingMoreProvider = StateProvider<bool>((ref) => false);
final restaurantListHasMoreProvider = StateProvider<bool>((ref) => false);
final restaurantListTotalProvider = StateProvider<int>((ref) => 0);
final restaurantListErrorProvider = StateProvider<String?>((ref) => null);

final restaurantListProvider =
    StateNotifierProvider<RestaurantListNotifier, List<FoodRestaurant>>(
  (ref) => RestaurantListNotifier(ref),
);

class RestaurantListNotifier extends StateNotifier<List<FoodRestaurant>> {
  RestaurantListNotifier(this._ref) : super(const []) {
    Future.microtask(() => refreshRestaurants());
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
  bool? _lastVegetarian;
  bool? _lastOpenNow;
  int? _lastMaxMinutes;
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
          refreshRestaurants(
            search: _lastSearch,
            category: _lastCategory,
            sort: _lastSort,
            minRating: _lastMinRating,
            freeDelivery: _lastFreeDelivery,
            hasOffers: _lastHasOffers,
            vegetarian: _lastVegetarian,
            openNow: _lastOpenNow,
            maxMinutes: _lastMaxMinutes,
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

  Future<void> refreshRestaurants({
    String? search,
    String? category,
    String? sort,
    double? minRating,
    bool? freeDelivery,
    bool? hasOffers,
    bool? vegetarian,
    bool? openNow,
    int? maxMinutes,
    int limit = 15,
  }) async {
    _lastSearch = search;
    _lastCategory = category;
    _lastSort = sort;
    _lastMinRating = minRating;
    _lastFreeDelivery = freeDelivery;
    _lastHasOffers = hasOffers;
    _lastVegetarian = vegetarian;
    _lastOpenNow = openNow;
    _lastMaxMinutes = maxMinutes;
    _limit = limit;
    _page = 1;
    final reqId = ++_requestSeq;

    _isFetching = true;
    _ref.read(restaurantListLoadingProvider.notifier).state = true;
    _ref.read(restaurantListErrorProvider.notifier).state = null;

    try {
      final delivery = _ref.read(foodGroceryDeliveryProvider);
      final selected = delivery.selectedAddress;
      final lat = selected?.latitude;
      final lng = selected?.longitude;
      final ds = _ref.read(foodGroceryRemoteDatasourceProvider);
      final res = await ds.getRestaurantsPaginated(
        search: search,
        category: category,
        sort: sort,
        lat: lat,
        lng: lng,
        minRating: minRating,
        freeDelivery: freeDelivery,
        hasOffers: hasOffers,
        vegetarian: vegetarian,
        openNow: openNow,
        maxMinutes: maxMinutes,
        page: 1,
        limit: limit,
      );
      if (mounted && reqId == _requestSeq) {
        state = res.items;
        _hasMore = res.hasMore;
        _ref.read(restaurantListHasMoreProvider.notifier).state = res.hasMore;
        _ref.read(restaurantListTotalProvider.notifier).state = res.total;
      }
    } catch (e) {
      if (mounted && reqId == _requestSeq) {
        _ref.read(restaurantListErrorProvider.notifier).state =
            'Unable to load restaurants. Pull down or tap Retry.';
      }
    } finally {
      if (reqId == _requestSeq) {
        _isFetching = false;
        if (mounted) {
          _ref.read(restaurantListLoadingProvider.notifier).state = false;
        }
      }
    }
  }

  Future<void> loadMoreRestaurants() async {
    if (_isFetching || _isLoadingMore || !_hasMore) return;
    _isLoadingMore = true;
    _ref.read(restaurantListLoadingMoreProvider.notifier).state = true;

    try {
      final nextPage = _page + 1;
      final delivery = _ref.read(foodGroceryDeliveryProvider);
      final selected = delivery.selectedAddress;
      final ds = _ref.read(foodGroceryRemoteDatasourceProvider);
      final res = await ds.getRestaurantsPaginated(
        search: _lastSearch,
        category: _lastCategory,
        sort: _lastSort,
        lat: selected?.latitude,
        lng: selected?.longitude,
        minRating: _lastMinRating,
        freeDelivery: _lastFreeDelivery,
        hasOffers: _lastHasOffers,
        vegetarian: _lastVegetarian,
        openNow: _lastOpenNow,
        maxMinutes: _lastMaxMinutes,
        page: nextPage,
        limit: _limit,
      );
      if (mounted) {
        _page = nextPage;
        final existingIds = state.map((r) => r.id).toSet();
        final nextItems = [
          ...state,
          ...res.items.where((r) => !existingIds.contains(r.id)),
        ];
        state = nextItems;
        _hasMore = res.hasMore;
        _ref.read(restaurantListHasMoreProvider.notifier).state = res.hasMore;
        _ref.read(restaurantListTotalProvider.notifier).state = res.total;
      }
    } catch (_) {
      // Keep already loaded items on transient load-more failure
    } finally {
      _isLoadingMore = false;
      if (mounted) {
        _ref.read(restaurantListLoadingMoreProvider.notifier).state = false;
      }
    }
  }

  Future<void> toggleFavourite(String restaurantId) async {
    final previous = state;
    state = [
      for (final restaurant in state)
        if (restaurant.id == restaurantId)
          restaurant.copyWith(isFavourite: !restaurant.isFavourite)
        else
          restaurant,
    ];

    try {
      final ds = _ref.read(foodGroceryRemoteDatasourceProvider);
      await ds.toggleFavourite(restaurantId);
    } catch (_) {
      if (mounted) {
        state = previous;
      }
    }
  }
}
