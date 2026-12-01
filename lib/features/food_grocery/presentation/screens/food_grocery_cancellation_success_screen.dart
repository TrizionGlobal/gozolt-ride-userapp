import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/router/route_names.dart';

class FoodGroceryCancellationSuccessScreen extends StatelessWidget {
  final double refundAmount;
  final String paymentMethod;
  final String refundStatus;
  final String refundDays;
  final String? orderReference;

  const FoodGroceryCancellationSuccessScreen({
    super.key,
    required this.refundAmount,
    this.paymentMethod = 'CASH',
    this.refundStatus = 'NOT_APPLICABLE',
    this.refundDays = '3-5 business days',
    this.orderReference,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isCash = paymentMethod.toUpperCase() == 'CASH';
    final bool isFailedRefund = refundStatus.toUpperCase() == 'FAILED';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),

              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: (isFailedRefund ? Colors.amber : Colors.green)
                      .withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isFailedRefund
                      ? Icons.warning_amber_rounded
                      : Icons.check_circle_outline,
                  color: isFailedRefund ? Colors.amber[700] : Colors.green,
                  size: 60,
                ),
              ),
              const SizedBox(height: 28),

              Text(
                'Order Cancelled',
                style: AppTextStyles.headlineMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isDark
                      ? AppColors.textPrimary
                      : AppColors.textPrimaryLight,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),

              if (orderReference != null && orderReference!.isNotEmpty) ...[
                Text(
                  orderReference!,
                  style: AppTextStyles.labelLarge.copyWith(
                    color: AppColors.primaryGold,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
              ],

              Text(
                isFailedRefund
                    ? 'Your order was cancelled, but the automated refund requires manual review.'
                    : 'Your food & grocery order has been successfully cancelled because no delivery partner was available.',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),

              if (!isCash && refundAmount > 0)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.surfaceDark : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isFailedRefund
                          ? Colors.amber.withValues(alpha: 0.4)
                          : (isDark
                              ? AppColors.borderDark
                              : AppColors.borderLight),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            isFailedRefund
                                ? Icons.access_time_rounded
                                : Icons.check_circle,
                            size: 18,
                            color: isFailedRefund
                                ? Colors.amber[700]
                                : Colors.green,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isFailedRefund
                                ? 'Refund Pending Manual Review'
                                : 'Refund Initiated',
                            style: AppTextStyles.titleMedium.copyWith(
                              color: isFailedRefund
                                  ? Colors.amber[800]
                                  : AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '€${refundAmount.toStringAsFixed(2)}',
                        style: AppTextStyles.headlineLarge.copyWith(
                          color: isFailedRefund
                              ? Colors.amber[700]
                              : Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        isFailedRefund
                            ? 'The automated gateway refund encountered a delay. Our support team has been notified and will manually credit €${refundAmount.toStringAsFixed(2)} back to your original payment method within $refundDays.'
                            : 'The refundable amount will be credited to your original payment method within $refundDays.',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: isDark
                              ? AppColors.textPrimary
                              : AppColors.textPrimaryLight,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.surfaceDark : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark
                          ? AppColors.borderDark
                          : AppColors.borderLight,
                    ),
                  ),
                  child: Text(
                    isCash
                        ? 'Cash on Delivery selected — no online payment was charged, so no refund is required.'
                        : 'No refund is applicable for this order.',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: isDark
                          ? AppColors.textPrimary
                          : AppColors.textPrimaryLight,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

              const Spacer(),

              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: () => context.goNamed(RouteNames.home),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGold,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'Back to Home',
                    style: AppTextStyles.titleMedium.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
