import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/router/route_names.dart';
import '../providers/food_grocery_cart_provider.dart';
import '../providers/food_grocery_delivery_provider.dart';
import '../providers/food_grocery_delivery_verification_provider.dart';
import '../providers/food_grocery_order_provider.dart';

class FoodGroceryOrderCompletedScreen extends ConsumerWidget {
  const FoodGroceryOrderCompletedScreen({
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final order = ref.watch(
      foodGroceryOrderProvider,
    );

    final cart = ref.watch(
      foodGroceryCartProvider,
    );

    final delivery = ref.watch(
      foodGroceryDeliveryProvider,
    );

    final verification = ref.watch(
      foodGroceryDeliveryVerificationProvider,
    );

    final orderReference = order.displayBookingId.isNotEmpty
        ? order.displayBookingId
        : (verification.orderId.trim().isNotEmpty
            ? verification.orderId
            : 'GZ-FG-COMPLETED');

    final supplierName = order.orderData?['business']?['name'] as String? ??
        order.orderData?['businessName'] as String? ??
        cart.supplierName ??
        'Supplier';

    final deliveryAddress =
        delivery.selectedAddress?.fullAddress ?? 'Selected delivery address';

    final total = verification.amount > 0 ? verification.amount : order.total;
    final goCoinsDiscount =
        (order.orderData?['goCoinsDiscount'] as num?)?.toDouble() ??
            cart.discount;
    final goCoinsUsed =
        (order.orderData?['goCoinsUsed'] as num?)?.toInt() ?? 0;
    final goCoinsEarned = total.floor();

    final backendPaymentMethod =
        order.orderData?['paymentMethod']?.toString().toUpperCase();
    final backendPaymentStatus =
        order.orderData?['paymentStatus']?.toString().toUpperCase();
    final cashCollected = order.orderData?['cashCollected'] == true;
    final isCashOrder = backendPaymentMethod == 'CASH' ||
        verification.paymentStatus !=
            FoodGroceryDeliveryPaymentStatus.paidOnline;

    final String paymentMethod;
    final String paymentStatus;
    final Color paymentStatusColor;

    if (!isCashOrder) {
      paymentMethod = 'Card';
      paymentStatus = 'Paid online';
      paymentStatusColor = AppColors.success;
    } else if (cashCollected ||
        backendPaymentStatus == 'COMPLETED' ||
        verification.paymentStatus ==
            FoodGroceryDeliveryPaymentStatus.cashCollected) {
      paymentMethod = 'Cash';
      paymentStatus = 'Cash payment completed';
      paymentStatusColor = AppColors.success;
    } else {
      paymentMethod = 'Cash';
      paymentStatus = 'Payment pending';
      paymentStatusColor = AppColors.error;
    }

    void handleBackToHome() {
      ref.read(foodGroceryOrderProvider.notifier).reset();
      context.goNamed(RouteNames.foodGroceryHome);
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          handleBackToHome();
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              16,
              18,
              16,
              28,
            ),
            children: [
                _SuccessCard(
                  isDark: isDark,
                  orderReference: orderReference,
                ),
                const SizedBox(height: 14),
                _OrderSummaryCard(
                  isDark: isDark,
                  supplierName: supplierName,
                  deliveryAddress: deliveryAddress,
                  total: total,
                ),
                const SizedBox(height: 14),
                _PaymentSummaryCard(
                  isDark: isDark,
                  paymentMethod: paymentMethod,
                  paymentStatus: paymentStatus,
                  paymentStatusColor: paymentStatusColor,
                ),
                if (goCoinsEarned > 0 || goCoinsDiscount > 0) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.cardDark : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.primaryGold.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Column(
                      children: [
                        if (goCoinsDiscount > 0) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                goCoinsUsed > 0
                                    ? 'GoCoins Redeemed ($goCoinsUsed)'
                                    : 'GoCoins Discount',
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: isDark
                                      ? AppColors.textSecondary
                                      : AppColors.textSecondaryLight,
                                ),
                              ),
                              Text(
                                '-€${goCoinsDiscount.toStringAsFixed(2)}',
                                style: AppTextStyles.bodyMedium.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryGold,
                                ),
                              ),
                            ],
                          ),
                          if (goCoinsEarned > 0) const SizedBox(height: 8),
                        ],
                        if (goCoinsEarned > 0)
                          Row(
                            children: [
                              const Icon(
                                Icons.monetization_on_rounded,
                                color: AppColors.primaryGold,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '+$goCoinsEarned GoCoins earned',
                                  style: AppTextStyles.bodyMedium.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryGold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                _HelpCard(
                  isDark: isDark,
                  onTap: order.orderId != null && order.orderId!.isNotEmpty
                      ? () {
                          final rawItems = (order.orderData?['items']
                                      as List<dynamic>?)
                                  ?.whereType<Map>()
                                  .map((e) => Map<String, dynamic>.from(e))
                                  .toList() ??
                              <Map<String, dynamic>>[];
                          context.pushNamed(
                            RouteNames.foodGroceryReportIssue,
                            extra: <String, dynamic>{
                              'orderId': order.orderId!,
                              'displayOrderId': orderReference,
                              'supplierName': supplierName,
                              'supplierImageUrl':
                                  order.orderData?['business']?['imageUrl']
                                          ?.toString() ??
                                      order.orderData?['businessImageUrl']
                                          ?.toString(),
                              'items': rawItems,
                            },
                          );
                        }
                      : null,
                ),
              ],
            ),
          ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            16,
            10,
            16,
            12,
          ),
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : Colors.white,
            border: Border(
              top: BorderSide(
                color: isDark ? AppColors.borderDark : AppColors.borderLight,
              ),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (order.orderData?['isRated'] != true &&
                  order.orderData?['rating'] == null) ...[
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () {
                      context.pushNamed(
                        RouteNames.foodGroceryRatingReview,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryGold,
                      foregroundColor: AppColors.backgroundDark,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    child: Text(
                      'Rate Your Order',
                      style: AppTextStyles.labelLarge.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 9),
              ],
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton(
                  onPressed: () {
                    ref.read(foodGroceryOrderProvider.notifier).reset();
                    context.goNamed(
                      RouteNames.foodGroceryHome,
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: isDark
                        ? AppColors.textPrimary
                        : AppColors.textPrimaryLight,
                    side: BorderSide(
                      color:
                          isDark ? AppColors.borderDark : AppColors.borderLight,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'Back to Food & Groceries',
                    style: AppTextStyles.labelLarge.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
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

class _SuccessCard extends StatelessWidget {
  const _SuccessCard({
    required this.isDark,
    required this.orderReference,
  });

  final bool isDark;
  final String orderReference;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(
          alpha: isDark ? 0.14 : 0.10,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.success.withValues(
            alpha: 0.35,
          ),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: AppColors.success.withValues(
                alpha: 0.15,
              ),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_rounded,
              size: 42,
              color: AppColors.success,
            ),
          ),
          const SizedBox(height: 13),
          Text(
            'Order delivered successfully',
            textAlign: TextAlign.center,
            style: AppTextStyles.titleLarge.copyWith(
              color:
                  isDark ? AppColors.textPrimary : AppColors.textPrimaryLight,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Thank you for ordering with GOZOLT.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark
                  ? AppColors.textSecondary
                  : AppColors.textSecondaryLight,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 13,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: isDark ? AppColors.backgroundDark : Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                Text(
                  'ORDER ID',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.primaryGoldDark,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  orderReference,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isDark
                        ? AppColors.textPrimary
                        : AppColors.textPrimaryLight,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderSummaryCard extends StatelessWidget {
  const _OrderSummaryCard({
    required this.isDark,
    required this.supplierName,
    required this.deliveryAddress,
    required this.total,
  });

  final bool isDark;
  final String supplierName;
  final String deliveryAddress;
  final double total;

  @override
  Widget build(BuildContext context) {
    return _CompletedSectionCard(
      isDark: isDark,
      title: 'ORDER SUMMARY',
      icon: Icons.receipt_long_outlined,
      children: [
        _CompletedRow(
          isDark: isDark,
          label: 'Supplier',
          value: supplierName,
        ),
        const SizedBox(height: 11),
        _CompletedRow(
          isDark: isDark,
          label: 'Delivered to',
          value: deliveryAddress,
          maxLines: 2,
        ),
        const SizedBox(height: 11),
        _CompletedRow(
          isDark: isDark,
          label: 'Final total',
          value: '€${total.toStringAsFixed(2)}',
          emphasize: true,
        ),
      ],
    );
  }
}

class _PaymentSummaryCard extends StatelessWidget {
  const _PaymentSummaryCard({
    required this.isDark,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.paymentStatusColor,
  });

  final bool isDark;
  final String paymentMethod;
  final String paymentStatus;
  final Color paymentStatusColor;

  @override
  Widget build(BuildContext context) {
    return _CompletedSectionCard(
      isDark: isDark,
      title: 'PAYMENT',
      icon: Icons.account_balance_wallet_outlined,
      children: [
        _CompletedRow(
          isDark: isDark,
          label: 'Payment method',
          value: paymentMethod,
        ),
        const SizedBox(height: 11),
        _CompletedRow(
          isDark: isDark,
          label: 'Payment status',
          value: paymentStatus,
          valueColor: paymentStatusColor,
          emphasize: true,
        ),
      ],
    );
  }
}

class _HelpCard extends StatelessWidget {
  const _HelpCard({
    required this.isDark,
    this.onTap,
  });

  final bool isDark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Icon(
              Icons.report_problem_outlined,
              size: 21,
              color: AppColors.primaryGoldDark,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Something wrong with your order items? Tap here to report an issue to the restaurant/store.',
                style: AppTextStyles.bodySmall.copyWith(
                  color: isDark
                      ? AppColors.textSecondary
                      : AppColors.textSecondaryLight,
                  height: 1.4,
                ),
              ),
            ),
            if (onTap != null)
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: isDark
                    ? AppColors.textSecondary
                    : AppColors.textSecondaryLight,
              ),
          ],
        ),
      ),
    );
  }
}

class _CompletedSectionCard extends StatelessWidget {
  const _CompletedSectionCard({
    required this.isDark,
    required this.title,
    required this.icon,
    required this.children,
  });

  final bool isDark;
  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: AppColors.primaryGoldDark,
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: AppTextStyles.labelSmall.copyWith(
                  color: isDark
                      ? AppColors.textPrimary
                      : AppColors.textPrimaryLight,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          ...children,
        ],
      ),
    );
  }
}

class _CompletedRow extends StatelessWidget {
  const _CompletedRow({
    required this.isDark,
    required this.label,
    required this.value,
    this.valueColor,
    this.maxLines = 1,
    this.emphasize = false,
  });

  final bool isDark;
  final String label;
  final String value;
  final Color? valueColor;
  final int maxLines;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark
                  ? AppColors.textSecondary
                  : AppColors.textSecondaryLight,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 6,
          child: Text(
            value,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: AppTextStyles.bodySmall.copyWith(
              color: valueColor ??
                  (emphasize
                      ? (isDark
                          ? AppColors.textPrimary
                          : AppColors.textPrimaryLight)
                      : (isDark
                          ? AppColors.textSecondary
                          : AppColors.textSecondaryLight)),
              fontWeight: emphasize ? FontWeight.w700 : FontWeight.w400,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }
}
