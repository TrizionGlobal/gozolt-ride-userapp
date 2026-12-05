import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/food_grocery_remote_datasource.dart';

class FoodGroceryRatingState {
  const FoodGroceryRatingState({
    this.overallRating = 0,
    this.supplierRating = 0,
    this.deliveryRating = 0,
    this.selectedTags = const <String>{},
    this.comment = '',
    this.isSubmitting = false,
    this.isSubmitted = false,
    this.errorMessage,
  });

  final int overallRating;
  final int supplierRating;
  final int deliveryRating;
  final Set<String> selectedTags;
  final String comment;
  final bool isSubmitting;
  final bool isSubmitted;
  final String? errorMessage;

  bool get canSubmit =>
      overallRating > 0 &&
      supplierRating > 0 &&
      deliveryRating > 0 &&
      !isSubmitting;

  FoodGroceryRatingState copyWith({
    int? overallRating,
    int? supplierRating,
    int? deliveryRating,
    Set<String>? selectedTags,
    String? comment,
    bool? isSubmitting,
    bool? isSubmitted,
    String? errorMessage,
    bool clearError = false,
  }) {
    return FoodGroceryRatingState(
      overallRating: overallRating ?? this.overallRating,
      supplierRating: supplierRating ?? this.supplierRating,
      deliveryRating: deliveryRating ?? this.deliveryRating,
      selectedTags: selectedTags ?? this.selectedTags,
      comment: comment ?? this.comment,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isSubmitted: isSubmitted ?? this.isSubmitted,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class FoodGroceryRatingNotifier extends StateNotifier<FoodGroceryRatingState> {
  FoodGroceryRatingNotifier(this._datasource)
      : super(const FoodGroceryRatingState());

  final FoodGroceryRemoteDatasource _datasource;

  void setOverallRating(int rating) {
    state = state.copyWith(
      overallRating: rating,
      clearError: true,
    );
  }

  void setSupplierRating(int rating) {
    state = state.copyWith(
      supplierRating: rating,
      clearError: true,
    );
  }

  void setDeliveryRating(int rating) {
    state = state.copyWith(
      deliveryRating: rating,
      clearError: true,
    );
  }

  void toggleTag(String tag) {
    final updatedTags = Set<String>.from(
      state.selectedTags,
    );

    if (updatedTags.contains(tag)) {
      updatedTags.remove(tag);
    } else {
      updatedTags.add(tag);
    }

    state = state.copyWith(
      selectedTags: updatedTags,
      clearError: true,
    );
  }

  void setComment(String value) {
    state = state.copyWith(
      comment: value,
      clearError: true,
    );
  }

  Future<bool> submitReview({
    required String orderId,
    required String supplierName,
  }) async {
    if (!state.canSubmit) {
      state = state.copyWith(
        errorMessage: 'Please complete all three ratings before submitting.',
      );
      return false;
    }

    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
    );

    try {
      await _datasource.rateOrder(
        orderId: orderId,
        overallRating: state.overallRating,
        supplierRating: state.supplierRating,
        deliveryRating: state.deliveryRating,
        tags: state.selectedTags.toList(),
        comment: state.comment.trim().isEmpty ? null : state.comment.trim(),
      );

      state = state.copyWith(
        isSubmitting: false,
        isSubmitted: true,
        clearError: true,
      );

      return true;
    } catch (e) {
      String message = 'Unable to submit your review. Please try again.';
      if (e is DioException) {
        if (e.response?.statusCode == 409) {
          message = 'This order has already been rated.';
        } else {
          final data = e.response?.data;
          if (data is Map && data['message'] != null) {
            message = data['message'].toString();
          }
        }
      }
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: message,
      );

      return false;
    }
  }

  void reset() {
    state = const FoodGroceryRatingState();
  }
}

final foodGroceryRatingProvider =
    StateNotifierProvider<FoodGroceryRatingNotifier, FoodGroceryRatingState>(
  (ref) => FoodGroceryRatingNotifier(
    ref.read(foodGroceryRemoteDatasourceProvider),
  ),
);
