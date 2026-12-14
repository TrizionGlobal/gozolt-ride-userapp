import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/utils/string_extensions.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/widgets/shimmer_loading.dart';
import '../providers/food_grocery_cart_provider.dart';
import '../providers/food_grocery_delivery_provider.dart';
import '../providers/food_grocery_order_provider.dart';
import '../providers/restaurant_list_provider.dart';
import '../providers/grocery_store_list_provider.dart';
import '../../data/datasources/food_grocery_remote_datasource.dart';
import '../../data/models/food_grocery_delivery_address.dart';
import '../../data/models/food_restaurant.dart';
import '../../data/models/grocery_store.dart';
import '../widgets/smart_product_image.dart';
import 'food_grocery_delivery_address_screen.dart';
import 'food_grocery_map_location_picker_screen.dart';

class FoodGroceryHomeScreen extends ConsumerStatefulWidget {
  const FoodGroceryHomeScreen({super.key});

  @override
  ConsumerState<FoodGroceryHomeScreen> createState() => _FoodGroceryHomeScreenState();
}

class _FoodGroceryHomeScreenState extends ConsumerState<FoodGroceryHomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  String _searchQuery = '';
  bool _hasPromptedAddressModal = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      ref.read(foodGroceryOrderProvider.notifier).getActiveOrder();
      await ref
          .read(foodGroceryDeliveryProvider.notifier)
          .refreshAddresses();
      if (!mounted) return;
      _maybePromptAddressSheet(ref.read(foodGroceryDeliveryProvider));
    });
  }

  void _maybePromptAddressSheet(FoodGroceryDeliveryState delivery) {
    if (_hasPromptedAddressModal) return;
    if (delivery.addresses.isEmpty && delivery.currentLocationAddress != null) {
      _hasPromptedAddressModal = true;
      showFoodGroceryAddressFormSheet(context, ref);
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _runSearch(String query) {
    final trimmed = query.trim();
    ref.read(restaurantListProvider.notifier).refreshRestaurants(
          search: trimmed.isEmpty ? null : trimmed,
        );
    ref.read(groceryStoreListProvider.notifier).refreshStores(
          search: trimmed.isEmpty ? null : trimmed,
        );
  }

  void _onSearchChanged(String value) {
    setState(() {
      _searchQuery = value;
    });
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      _runSearch(_searchQuery);
    });
  }

  void _changeLocation() {
    context.pushNamed(
      RouteNames.foodGroceryDeliveryAddress,
      queryParameters: const {'mode': 'change_location'},
    );
  }

  Future<void> _pickLocationOnMap() async {
    final selected = ref.read(foodGroceryDeliveryProvider).selectedAddress;
    final picked =
        await Navigator.of(context).push<FoodGroceryDeliveryAddress>(
      MaterialPageRoute(
        builder: (_) => FoodGroceryMapLocationPickerScreen(
          initialLatitude: selected?.latitude,
          initialLongitude: selected?.longitude,
        ),
      ),
    );
    if (picked == null || !mounted) return;
    await showFoodGroceryAddressFormSheet(
      context,
      ref,
      prefilledLocation: picked,
    );
  }

  void _openFood() {
    context.pushNamed(
      RouteNames.foodGroceryRestaurants,
    );
  }

  void _openGrocery() {
    context.pushNamed(
      RouteNames.foodGroceryStores,
    );
  }

  void _openTracking() {
    final order = ref.read(foodGroceryOrderProvider);
    if (order.isSupplierAccepted) {
      context.pushNamed(RouteNames.foodGroceryLiveTracking);
    } else {
      context.pushNamed(RouteNames.foodGroceryAwaitingSupplier);
    }
  }

  Future<void> _refreshPage() async {
    final trimmed = _searchQuery.trim();
    final search = trimmed.isEmpty ? null : trimmed;
    await Future.wait<void>([
      ref.read(foodGroceryOrderProvider.notifier).getActiveOrder(),
      ref.read(foodGroceryDeliveryProvider.notifier).refreshAddresses(),
      ref
          .read(restaurantListProvider.notifier)
          .refreshRestaurants(search: search),
      ref.read(groceryStoreListProvider.notifier).refreshStores(search: search),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    ref.listen<FoodGroceryDeliveryState>(foodGroceryDeliveryProvider,
        (prev, next) {
      if (prev?.currentLocationAddress == null &&
          next.currentLocationAddress != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _maybePromptAddressSheet(next);
        });
      }
    });

    final delivery = ref.watch(foodGroceryDeliveryProvider);
    final deliveryLocation =
        delivery.selectedAddress?.locality.isNotEmpty == true
            ? delivery.selectedAddress!.locality
            : (delivery.selectedAddress?.city.isNotEmpty == true
                ? delivery.selectedAddress!.city
                : 'Set delivery location');

    final order = ref.watch(foodGroceryOrderProvider);
    final cart = ref.watch(foodGroceryCartProvider);
    final hasActiveOrder = order.hasActiveOrder;

    final backgroundColor =
        isDark ? AppColors.backgroundDark : AppColors.backgroundLight;

    void handleBack() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.goNamed(RouteNames.home);
      }
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        handleBack();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
        backgroundColor: backgroundColor,
        body: RefreshIndicator(
          color: AppColors.primaryGold,
          onRefresh: _refreshPage,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            children: [
            _HomeHeroHeader(
              deliveryLocation: deliveryLocation,
              isDark: isDark,
              onTapLocation: _pickLocationOnMap,
              onChangeLocation: _changeLocation,
              onBackPressed: handleBack,
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SearchField(
                    controller: _searchController,
                    isDark: isDark,
                    onChanged: _onSearchChanged,
                    onClear: () {
                      _searchController.clear();
                      _onSearchChanged('');
                    },
                    onSubmitted: (value) {
                      _searchDebounce?.cancel();
                      _runSearch(value);
                    },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _ServiceCard(
                          title: 'Food',
                          subtitle: 'Restaurants &\nmeals',
                          imageAsset:
                              'assets/images/food_grocery_images/food_category_card.png',
                          fallbackIcon: Icons.restaurant_rounded,
                          gradientColors: const [
                            Color(0xFFFFFBEB),
                            Color(0xFFFEF3C7),
                          ],
                          arrowBgColor: AppColors.primaryGold,
                          arrowIconColor: AppColors.backgroundDark,
                          isDark: isDark,
                          useFullBackgroundImage: true,
                          onTap: _openFood,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _ServiceCard(
                          title: 'Groceries',
                          subtitle: 'Daily essentials\n& more',
                          imageAsset:
                              'assets/images/food_grocery_images/groceries_category_card.png',
                          fallbackIcon: Icons.local_grocery_store_rounded,
                          gradientColors: const [
                            Color(0xFFF0FDF4),
                            Color(0xFFDCFCE7),
                          ],
                          arrowBgColor: const Color(0xFF16A34A),
                          arrowIconColor: Colors.white,
                          isDark: isDark,
                          useFullBackgroundImage: true,
                          onTap: _openGrocery,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const _MaltaPromoBanner(),
                  if (hasActiveOrder) ...[
                    const SizedBox(height: 18),
                    _ActiveOrderCard(
                      isDark: isDark,
                      title: order.trackingTitle,
                      subtitle:
                          '${order.displayBookingId} • €${order.total.toStringAsFixed(2)}',
                      onTrackOrder: _openTracking,
                    ),
                  ],
                  const SizedBox(height: 18),
                  _SectionHeading(
                    title: 'Popular Restaurants',
                    subtitle: 'Top rated restaurants near you',
                    badgeIcon: Icons.restaurant_rounded,
                    badgeColor: const Color(0xFFEF4444),
                    badgeBgColor: const Color(0xFFFEE2E2),
                    isDark: isDark,
                    actionText: 'See All',
                    onActionPressed: _openFood,
                  ),
                  const SizedBox(height: 12),
                  Builder(
                    builder: (context) {
                      final restaurants = ref.watch(restaurantListProvider);
                      final isLoading = ref.watch(restaurantListLoadingProvider);
                      final error = ref.watch(restaurantListErrorProvider);

                      if (isLoading && restaurants.isEmpty) {
                        return _SupplierCardSkeletonList(isDark: isDark);
                      }

                      if (error != null && restaurants.isEmpty) {
                        return Container(
                          height: 140,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.surfaceDark
                                : AppColors.surfaceLight,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isDark
                                  ? AppColors.borderDark
                                  : AppColors.borderLight,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                error,
                                textAlign: TextAlign.center,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: isDark
                                      ? AppColors.textSecondary
                                      : AppColors.textSecondaryLight,
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextButton.icon(
                                onPressed: () => ref
                                    .read(restaurantListProvider.notifier)
                                    .refreshRestaurants(),
                                icon: const Icon(Icons.refresh_rounded, size: 16),
                                label: const Text('Retry'),
                              ),
                            ],
                          ),
                        );
                      }

                      final deliveryState =
                          ref.watch(foodGroceryDeliveryProvider);
                      final userLat =
                          deliveryState.selectedAddress?.latitude;
                      final userLng =
                          deliveryState.selectedAddress?.longitude;
                      final liveMaxRadius = ref
                          .watch(foodGroceryPricingConfigProvider)
                          .valueOrNull
                          ?.maxDeliveryRadiusKm;
                      final query = _searchQuery.trim().toLowerCase();
                      final filteredRestaurants = restaurants.where((r) {
                        if (!r.isOrderable) return false;
                        if (!r.isDeliverableTo(
                          userLat,
                          userLng,
                          maxDeliveryRadiusKmOverride: liveMaxRadius,
                        )) {
                          return false;
                        }
                        if (query.isEmpty) return true;
                        return r.name.toLowerCase().contains(query) ||
                            r.cuisines.any(
                              (c) => c.toLowerCase().contains(query),
                            );
                      }).toList();

                      if (filteredRestaurants.isEmpty) {
                        return _EmptyVendorSectionCard(
                          isDark: isDark,
                          icon: Icons.restaurant_menu_rounded,
                          accentColor: const Color(0xFFEF4444),
                          title: query.isEmpty
                              ? 'No open restaurants nearby'
                              : 'No restaurants matching "${_searchQuery.trim()}"',
                          subtitle: query.isEmpty
                              ? 'Check back soon or try another delivery location.'
                              : 'Try searching with a different keyword.',
                        );
                      }

                      final nearbyRestaurants = [...filteredRestaurants]..sort(
                          (a, b) {
                            final d1 =
                                a.calculateDistanceTo(userLat, userLng) ??
                                    a.distanceKm;
                            final d2 =
                                b.calculateDistanceTo(userLat, userLng) ??
                                    b.distanceKm;
                            return d1.compareTo(d2);
                          },
                        );
                      final recommendedRestaurants =
                          nearbyRestaurants.take(10).toList();

                      return SizedBox(
                        height: 184,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: recommendedRestaurants.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(width: 12),
                          itemBuilder: (context, index) {
                            final restaurant = recommendedRestaurants[index];
                            final categoryText = restaurant.cuisines.isNotEmpty
                                ? '${restaurant.cuisines.take(2).map((c) => c.toTitleCase()).join(', ')} • Food'
                                : 'Food & Dining';
                            final isClosed = !restaurant.isOrderable;
                            final liveMaxRadius = ref
                                .watch(foodGroceryPricingConfigProvider)
                                .valueOrNull
                                ?.maxDeliveryRadiusKm;
                            final isOutOfRange = !restaurant.isDeliverableTo(
                              userLat,
                              userLng,
                              maxDeliveryRadiusKmOverride: liveMaxRadius,
                            );

                            return _SupplierCard(
                              name: restaurant.name.toTitleCase(),
                              imageUrl: restaurant.imageUrl,
                              category: categoryText,
                              rating: restaurant.formattedRatingText,
                              deliveryTime: restaurant.estimatedDeliveryTime,
                              icon: Icons.restaurant_rounded,
                              isDark: isDark,
                              statusText: restaurant.statusText,
                              statusColor: restaurant.effectiveStatus ==
                                          RestaurantOperationalStatus.closed ||
                                      restaurant.effectiveStatus ==
                                          RestaurantOperationalStatus
                                              .temporarilyUnavailable
                                  ? AppColors.error
                                  : AppColors.success,
                              isClosed: isClosed,
                              isOutOfRange: isOutOfRange,
                              preparationTime: restaurant.preparationTime,
                              distance: restaurant.dynamicDistanceText(
                                userLat,
                                userLng,
                              ),
                              onTap: () {
                                context.pushNamed(
                                  RouteNames.foodGroceryRestaurantDetails,
                                  extra: restaurant,
                                );
                              },
                            );
                          },
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  _SectionHeading(
                    title: 'Popular Grocery Stores',
                    subtitle: 'Daily essentials and fresh products',
                    badgeIcon: Icons.shopping_cart_rounded,
                    badgeColor: const Color(0xFF16A34A),
                    badgeBgColor: const Color(0xFFDCFCE7),
                    isDark: isDark,
                    actionText: 'See All',
                    onActionPressed: _openGrocery,
                  ),
                  const SizedBox(height: 12),
                  Builder(
                    builder: (context) {
                      final stores = ref.watch(groceryStoreListProvider);
                      final isLoading =
                          ref.watch(groceryStoreListLoadingProvider);
                      final error = ref.watch(groceryStoreListErrorProvider);

                      if (isLoading && stores.isEmpty) {
                        return _SupplierCardSkeletonList(isDark: isDark);
                      }

                      if (error != null && stores.isEmpty) {
                        return Container(
                          height: 140,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.surfaceDark
                                : AppColors.surfaceLight,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isDark
                                  ? AppColors.borderDark
                                  : AppColors.borderLight,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                error,
                                textAlign: TextAlign.center,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: isDark
                                      ? AppColors.textSecondary
                                      : AppColors.textSecondaryLight,
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextButton.icon(
                                onPressed: () => ref
                                    .read(groceryStoreListProvider.notifier)
                                    .refreshStores(),
                                icon: const Icon(Icons.refresh_rounded, size: 16),
                                label: const Text('Retry'),
                              ),
                            ],
                          ),
                        );
                      }

                      final deliveryState =
                          ref.watch(foodGroceryDeliveryProvider);
                      final userLat =
                          deliveryState.selectedAddress?.latitude;
                      final userLng =
                          deliveryState.selectedAddress?.longitude;
                      final liveMaxRadius = ref
                          .watch(foodGroceryPricingConfigProvider)
                          .valueOrNull
                          ?.maxDeliveryRadiusKm;
                      final query = _searchQuery.trim();
                      final filteredStores = stores.where((s) {
                        if (!s.isOrderable) return false;
                        if (!s.isDeliverableTo(
                          userLat,
                          userLng,
                          maxDeliveryRadiusKmOverride: liveMaxRadius,
                        )) {
                          return false;
                        }
                        if (query.isEmpty) return true;
                        return s.matchesSearch(query);
                      }).toList();

                      if (filteredStores.isEmpty) {
                        return _EmptyVendorSectionCard(
                          isDark: isDark,
                          icon: Icons.storefront_rounded,
                          accentColor: const Color(0xFF16A34A),
                          title: query.isEmpty
                              ? 'No open grocery stores nearby'
                              : 'No grocery stores matching "$query"',
                          subtitle: query.isEmpty
                              ? 'Check back soon or try another delivery location.'
                              : 'Try searching with a different keyword.',
                        );
                      }

                      final nearbyStores = [...filteredStores]..sort(
                          (a, b) {
                            final d1 =
                                a.calculateDistanceTo(userLat, userLng) ??
                                    a.distanceKm;
                            final d2 =
                                b.calculateDistanceTo(userLat, userLng) ??
                                    b.distanceKm;
                            return d1.compareTo(d2);
                          },
                        );
                      final recommendedStores = nearbyStores.take(10).toList();

                      return SizedBox(
                        height: 184,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: recommendedStores.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(width: 12),
                          itemBuilder: (context, index) {
                            final store = recommendedStores[index];
                            final categoryText = store.categoryText.isNotEmpty
                                ? store.categoryText
                                : 'Groceries & Essentials';
                            final isClosed = !store.isOrderable;
                            final liveMaxRadius = ref
                                .watch(foodGroceryPricingConfigProvider)
                                .valueOrNull
                                ?.maxDeliveryRadiusKm;
                            final isOutOfRange = !store.isDeliverableTo(
                              userLat,
                              userLng,
                              maxDeliveryRadiusKmOverride: liveMaxRadius,
                            );

                            return _SupplierCard(
                              name: store.name.toTitleCase(),
                              imageUrl: store.imageUrl,
                              category: categoryText,
                              rating: store.formattedRatingText,
                              deliveryTime: store.estimatedDeliveryTime,
                              icon: Icons.local_grocery_store_rounded,
                              isDark: isDark,
                              statusText: store.statusText,
                              statusColor: store.effectiveStatus ==
                                          GroceryStoreOperationalStatus
                                              .closed ||
                                      store.effectiveStatus ==
                                          GroceryStoreOperationalStatus
                                              .temporarilyUnavailable
                                  ? AppColors.error
                                  : AppColors.success,
                              isClosed: isClosed,
                              isOutOfRange: isOutOfRange,
                              preparationTime: store.preparationTime,
                              distance: store.dynamicDistanceText(
                                userLat,
                                userLng,
                              ),
                              onTap: () {
                                context.pushNamed(
                                  RouteNames.foodGroceryCatalogue,
                                  extra: store,
                                );
                              },
                            );
                          },
                        ),
                      );
                    },
                  ),
                ],
                ),
              ),
            ),
          ],
        ),
        ),
      bottomNavigationBar: cart.isNotEmpty
          ? SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.cardDark : Colors.white,
                  border: Border(
                    top: BorderSide(
                      color:
                          isDark ? AppColors.borderDark : AppColors.borderLight,
                    ),
                  ),
                ),
                child: SizedBox(
                  height: 54,
                  child: ElevatedButton(
                    onPressed: () {
                      context.pushNamed(RouteNames.foodGroceryCart);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryGold,
                      foregroundColor: AppColors.backgroundDark,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.backgroundDark.withValues(
                              alpha: 0.10,
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${cart.itemCount}',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.backgroundDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${cart.itemCount} ${cart.itemCount == 1 ? 'Item' : 'Items'} • €${cart.subtotal.toStringAsFixed(2)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.labelLarge.copyWith(
                                  color: AppColors.backgroundDark,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (cart.supplierName != null &&
                                  cart.supplierName!.trim().isNotEmpty)
                                Text(
                                  cart.supplierName!.toTitleCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.labelSmall.copyWith(
                                    color: AppColors.backgroundDark.withValues(
                                      alpha: 0.78,
                                    ),
                                    fontWeight: FontWeight.w500,
                                    fontSize: 11,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Text(
                          'View Cart',
                          style: AppTextStyles.labelLarge.copyWith(
                            color: AppColors.backgroundDark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 19,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          : null,
    ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.isDark,
    required this.onChanged,
    required this.onClear,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final bool isDark;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      textInputAction: TextInputAction.search,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      style: AppTextStyles.bodyMedium.copyWith(
        color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
      ),
      decoration: InputDecoration(
        hintText: 'Search for food, restaurants or groceries...',
        hintStyle: AppTextStyles.bodySmall.copyWith(
          color: isDark ? AppColors.textMuted : AppColors.textMutedLight,
          fontWeight: FontWeight.w400,
        ),
        prefixIcon: Icon(
          Icons.search_rounded,
          size: 21,
          color:
              isDark ? AppColors.textSecondary : AppColors.textSecondaryLight,
        ),
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (controller.text.isNotEmpty)
              IconButton(
                tooltip: 'Clear',
                onPressed: onClear,
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: isDark
                      ? AppColors.textSecondary
                      : AppColors.textSecondaryLight,
                ),
              ),
            IconButton(
              tooltip: 'Search',
              onPressed: () => onSubmitted(controller.text),
              icon: const Icon(
                Icons.arrow_forward_rounded,
                size: 19,
              ),
              color: AppColors.primaryGoldDark,
            ),
          ],
        ),
        filled: true,
        fillColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.primaryGold,
            width: 1.5,
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.subtitle,
    required this.isDark,
    this.badgeIcon,
    this.badgeColor,
    this.badgeBgColor,
    this.actionText,
    this.onActionPressed,
  });

  final String title;
  final String subtitle;
  final bool isDark;
  final IconData? badgeIcon;
  final Color? badgeColor;
  final Color? badgeBgColor;
  final String? actionText;
  final VoidCallback? onActionPressed;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (badgeIcon != null) ...[
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: badgeBgColor ?? AppColors.primaryGold.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              badgeIcon,
              size: 18,
              color: badgeColor ?? AppColors.primaryGoldDark,
            ),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTextStyles.titleSmall.copyWith(
                  color: isDark
                      ? AppColors.textPrimary
                      : AppColors.textPrimaryLight,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall.copyWith(
                  color: isDark
                      ? AppColors.textSecondary
                      : AppColors.textSecondaryLight,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        if (actionText != null && onActionPressed != null)
          TextButton(
            onPressed: onActionPressed,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  actionText!,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.primaryGoldDark,
                    fontWeight: FontWeight.w700,
                    fontSize: 11.5,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: AppColors.primaryGoldDark,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _HomeHeroHeader extends StatelessWidget {
  const _HomeHeroHeader({
    required this.deliveryLocation,
    required this.isDark,
    required this.onTapLocation,
    required this.onChangeLocation,
    required this.onBackPressed,
  });

  final String deliveryLocation;
  final bool isDark;
  final VoidCallback onTapLocation;
  final VoidCallback onChangeLocation;
  final VoidCallback onBackPressed;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(24),
            ),
            child: Container(
              color: const Color(0xFF0E498F),
              padding: EdgeInsets.only(
                top: (topInset - 38).clamp(12.0, 22.0),
              ),
              child: Image.asset(
                'assets/images/food_grocery_images/malta_header_bg.png',
                width: double.infinity,
                height: 200,
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
              ),
            ),
          ),
        ),
        Positioned(
          right: 14,
          top: topInset + 8,
          child: Material(
            color: Colors.black.withValues(alpha: 0.25),
            shape: const CircleBorder(),
            child: InkWell(
              onTap: onBackPressed,
              customBorder: const CircleBorder(),
              child: const Padding(
                padding: EdgeInsets.all(8),
                child: Icon(
                  Icons.close_rounded,
                  size: 20,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 0,
          child: Container(
              decoration: BoxDecoration(
                color: isDark ? AppColors.cardDark : Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.14),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 6,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: onTapLocation,
                      borderRadius: BorderRadius.circular(10),
                      child: Row(
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color:
                                  AppColors.primaryGold.withValues(alpha: 0.16),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.location_on_rounded,
                              size: 16,
                              color: AppColors.primaryGoldDark,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Deliver to',
                                  style: AppTextStyles.labelSmall.copyWith(
                                    color: isDark
                                        ? AppColors.textSecondary
                                        : AppColors.textSecondaryLight,
                                    fontSize: 9,
                                  ),
                                ),
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        deliveryLocation,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style:
                                            AppTextStyles.bodySmall.copyWith(
                                          color: isDark
                                              ? AppColors.textPrimary
                                              : AppColors.textPrimaryLight,
                                          fontWeight: FontWeight.w500,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      size: 15,
                                      color: isDark
                                          ? AppColors.textSecondary
                                          : AppColors.textSecondaryLight,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 22,
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    color:
                        isDark ? AppColors.borderDark : AppColors.borderLight,
                  ),
                  Material(
                    color: const Color(0xFFFEF9E7),
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      onTap: onChangeLocation,
                      borderRadius: BorderRadius.circular(20),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.tune_rounded,
                              size: 13,
                              color: AppColors.primaryGoldDark,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Change',
                              style: AppTextStyles.labelSmall.copyWith(
                                color: AppColors.backgroundDark,
                                fontWeight: FontWeight.w600,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
  }
}

class _MaltaPromoBanner extends StatefulWidget {
  const _MaltaPromoBanner();

  @override
  State<_MaltaPromoBanner> createState() => _MaltaPromoBannerState();
}

class _MaltaPromoBannerState extends State<_MaltaPromoBanner> {
  final PageController _pageController = PageController();
  Timer? _autoScrollTimer;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _autoScrollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_pageController.hasClients) return;
      final next = (_currentPage + 1) % 3;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 112,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: PageView(
              controller: _pageController,
              onPageChanged: (index) {
                setState(() {
                  _currentPage = index;
                });
              },
              children: [
                Image.asset(
                  'assets/images/food_grocery_images/malta_banner_bg.png',
                  width: double.infinity,
                  height: 112,
                  fit: BoxFit.cover,
                ),
                Image.asset(
                  'assets/images/food_grocery_images/malta_banner_bg_2.png',
                  width: double.infinity,
                  height: 112,
                  fit: BoxFit.cover,
                ),
                Image.asset(
                  'assets/images/food_grocery_images/malta_banner_bg_3.png',
                  width: double.infinity,
                  height: 112,
                  fit: BoxFit.cover,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(3, (index) {
            final isActive = index == _currentPage;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              margin: const EdgeInsets.symmetric(horizontal: 2.5),
              width: isActive ? 14 : 4,
              height: 4,
              decoration: BoxDecoration(
                color: isActive
                    ? AppColors.primaryGold
                    : Colors.grey.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    required this.title,
    required this.subtitle,
    required this.imageAsset,
    required this.fallbackIcon,
    required this.gradientColors,
    required this.arrowBgColor,
    required this.arrowIconColor,
    required this.isDark,
    required this.onTap,
    this.useFullBackgroundImage = false,
  });

  final String title;
  final String subtitle;
  final String imageAsset;
  final IconData fallbackIcon;
  final List<Color> gradientColors;
  final Color arrowBgColor;
  final Color arrowIconColor;
  final bool isDark;
  final VoidCallback onTap;
  final bool useFullBackgroundImage;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 98,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: isDark
                ? null
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: gradientColors,
                  ),
            color: isDark ? AppColors.cardDark : null,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark
                  ? AppColors.borderDark
                  : arrowBgColor.withValues(alpha: 0.18),
            ),
          ),
          child: useFullBackgroundImage
              ? Image.asset(
                  imageAsset,
                  width: double.infinity,
                  height: double.infinity,
                  fit: BoxFit.fill,
                  errorBuilder: (_, __, ___) => Center(
                    child: Icon(
                      fallbackIcon,
                      size: 56,
                      color: arrowBgColor.withValues(alpha: 0.3),
                    ),
                  ),
                )
              : Stack(
                  children: [
                    Positioned(
                      right: -4,
                      bottom: -4,
                      child: Image.asset(
                        imageAsset,
                        width: 78,
                        height: 78,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Icon(
                          fallbackIcon,
                          size: 48,
                          color: arrowBgColor.withValues(alpha: 0.3),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: AppTextStyles.titleSmall.copyWith(
                              color: isDark
                                  ? AppColors.textPrimary
                                  : AppColors.textPrimaryLight,
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: isDark
                                  ? AppColors.textSecondary
                                  : AppColors.textSecondaryLight,
                              fontSize: 10.5,
                              height: 1.2,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: arrowBgColor,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.arrow_forward_rounded,
                              size: 14,
                              color: arrowIconColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _ActiveOrderCard extends StatelessWidget {
  const _ActiveOrderCard({
    required this.isDark,
    required this.title,
    required this.subtitle,
    required this.onTrackOrder,
  });

  final bool isDark;
  final String title;
  final String subtitle;
  final VoidCallback onTrackOrder;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primaryGold.withValues(alpha: 0.65),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.primaryGold.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.delivery_dining_rounded,
              size: 23,
              color: AppColors.primaryGoldDark,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isDark
                        ? AppColors.textPrimary
                        : AppColors.textPrimaryLight,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark
                        ? AppColors.textSecondary
                        : AppColors.textSecondaryLight,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onTrackOrder,
            child: Text(
              'Track',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.primaryGoldDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SupplierCardSkeletonList extends StatelessWidget {
  const _SupplierCardSkeletonList({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 188,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 3,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          return Container(
            width: 232,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : AppColors.cardLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? AppColors.borderDark : AppColors.borderLight,
              ),
            ),
            child: const ShimmerWrap(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerBox(
                    width: double.infinity,
                    height: 98,
                    borderRadius: 12,
                  ),
                  SizedBox(height: 10),
                  ShimmerText(width: 145, height: 13),
                  SizedBox(height: 6),
                  ShimmerText(width: 100, height: 11),
                  Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      ShimmerText(width: 55, height: 11),
                      ShimmerText(width: 65, height: 11),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SupplierCard extends StatelessWidget {
  const _SupplierCard({
    required this.name,
    this.imageUrl,
    required this.category,
    required this.rating,
    required this.deliveryTime,
    required this.icon,
    required this.isDark,
    required this.onTap,
    this.statusText,
    this.statusColor,
    this.isClosed = false,
    this.isOutOfRange = false,
    this.preparationTime,
    this.distance,
  });

  final String name;
  final String? imageUrl;
  final String category;
  final String rating;
  final String deliveryTime;
  final IconData icon;
  final bool isDark;
  final VoidCallback onTap;
  final String? statusText;
  final Color? statusColor;
  final bool isClosed;
  final bool isOutOfRange;
  final String? preparationTime;
  final String? distance;

  @override
  Widget build(BuildContext context) {
    final badgeText = isClosed
        ? statusText
        : (isOutOfRange
            ? 'Not Delivering'
            : (distance != null ? 'Nearby • $distance' : 'Nearby'));
    final isNearbyPill = !isClosed && !isOutOfRange;
    final badgeColor = isClosed
        ? (statusColor ?? AppColors.error)
        : (isOutOfRange ? AppColors.error : const Color(0xFFD1FAE5));
    final badgeTextColor =
        isNearbyPill ? const Color(0xFF065F46) : Colors.white;
    final timeLabel =
        (preparationTime != null && preparationTime!.trim().isNotEmpty)
            ? preparationTime!
            : deliveryTime;

    return Opacity(
      opacity: (isClosed || isOutOfRange) ? 0.75 : 1.0,
      child: Material(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: 232,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? AppColors.borderDark : AppColors.borderLight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    SmartProductImage(
                      imageUrl: imageUrl,
                      width: double.infinity,
                      height: 98,
                      fallbackIcon: icon,
                      customBorderRadius: const BorderRadius.vertical(
                        top: Radius.circular(15),
                      ),
                    ),
                    if (badgeText != null)
                      Positioned(
                        left: 10,
                        bottom: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isNearbyPill) ...[
                                Icon(
                                  Icons.verified_rounded,
                                  size: 13,
                                  color: badgeTextColor,
                                ),
                                const SizedBox(width: 4),
                              ],
                              Text(
                                badgeText,
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: badgeTextColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(11, 8, 11, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.titleSmall.copyWith(
                            color: isDark
                                ? AppColors.textPrimary
                                : AppColors.textPrimaryLight,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          category,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: isDark
                                ? AppColors.textSecondary
                                : AppColors.textSecondaryLight,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  size: 16,
                                  color: AppColors.primaryGoldDark,
                                ),
                                const SizedBox(width: 3),
                                Builder(
                                  builder: (context) {
                                    final countIdx = rating.indexOf(' (');
                                    final scorePart = countIdx > 0
                                        ? rating.substring(0, countIdx)
                                        : rating;
                                    final countPart = countIdx > 0
                                        ? rating.substring(countIdx)
                                        : '';
                                    return Text.rich(
                                      TextSpan(
                                        children: [
                                          TextSpan(
                                            text: scorePart,
                                            style: AppTextStyles.labelSmall
                                                .copyWith(
                                              color: isDark
                                                  ? AppColors.textPrimary
                                                  : AppColors.textPrimaryLight,
                                              fontWeight: FontWeight.w600,
                                              fontSize: 12,
                                            ),
                                          ),
                                          if (countPart.isNotEmpty)
                                            TextSpan(
                                              text: countPart,
                                              style: AppTextStyles.labelSmall
                                                  .copyWith(
                                                color: isDark
                                                    ? AppColors.textSecondary
                                                    : AppColors
                                                        .textSecondaryLight,
                                                fontWeight: FontWeight.w500,
                                                fontSize: 12,
                                              ),
                                            ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.access_time_rounded,
                                    size: 14,
                                    color: isDark
                                        ? AppColors.textSecondary
                                        : AppColors.textSecondaryLight,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      timeLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.labelSmall.copyWith(
                                        color: isDark
                                            ? AppColors.textSecondary
                                            : AppColors.textSecondaryLight,
                                        fontWeight: FontWeight.w500,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyVendorSectionCard extends StatelessWidget {
  const _EmptyVendorSectionCard({
    required this.isDark,
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
  });

  final bool isDark;
  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 22,
              color: accentColor,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.titleSmall.copyWith(
              color: isDark
                  ? AppColors.textPrimary
                  : AppColors.textPrimaryLight,
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark
                  ? AppColors.textSecondary
                  : AppColors.textSecondaryLight,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}
