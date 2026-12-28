import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../data/datasources/food_grocery_remote_datasource.dart';

class FoodGroceryReportIssueScreen extends ConsumerStatefulWidget {
  final String orderId;
  final String? displayOrderId;
  final String? supplierName;
  final String? supplierImageUrl;
  final List<Map<String, dynamic>> items;

  const FoodGroceryReportIssueScreen({
    super.key,
    required this.orderId,
    this.displayOrderId,
    this.supplierName,
    this.supplierImageUrl,
    this.items = const [],
  });

  @override
  ConsumerState<FoodGroceryReportIssueScreen> createState() =>
      _FoodGroceryReportIssueScreenState();
}

class _FoodGroceryReportIssueScreenState
    extends ConsumerState<FoodGroceryReportIssueScreen> {
  static const List<Map<String, dynamic>> _issueTypes = [
    {
      'value': 'MISSING_ITEM',
      'label': 'Missing Item',
      'icon': Icons.remove_shopping_cart_outlined,
    },
    {
      'value': 'WRONG_ITEM',
      'label': 'Wrong Item',
      'icon': Icons.swap_horiz_rounded,
    },
    {
      'value': 'DAMAGED_OR_SPILLED',
      'label': 'Damaged / Spilled',
      'icon': Icons.broken_image_outlined,
    },
    {
      'value': 'POOR_QUALITY',
      'label': 'Poor Quality',
      'icon': Icons.thumb_down_outlined,
    },
    {
      'value': 'COLD_OR_EXPIRED',
      'label': 'Cold / Expired',
      'icon': Icons.ac_unit_rounded,
    },
    {
      'value': 'PACKAGING_ISSUE',
      'label': 'Packaging Issue',
      'icon': Icons.inventory_2_outlined,
    },
    {
      'value': 'OTHER',
      'label': 'Other Issue',
      'icon': Icons.help_outline_rounded,
    },
  ];

  String _selectedIssueType = 'MISSING_ITEM';
  final Set<int> _selectedItemIndices = {};
  final TextEditingController _descriptionController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  final List<XFile> _selectedPhotos = [];
  bool _isSubmitting = false;

  Future<void> _captureLivePhoto() async {
    if (_selectedPhotos.length >= 4) return;
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
        maxWidth: 1600,
      );
      if (picked != null && mounted) {
        setState(() {
          _selectedPhotos.add(picked);
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not capture photo: $e')),
      );
    }
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submitIssue() async {
    final description = _descriptionController.text.trim();
    if (description.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please describe the issue you experienced.'),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final affectedItems = _selectedItemIndices.map((idx) {
        final item = widget.items[idx];
        return <String, dynamic>{
          if (item['id'] != null) 'orderItemId': item['id'].toString(),
          'productName': item['name']?.toString() ?? 'Order Item',
          'quantity': (item['quantity'] as num?)?.toInt() ?? 1,
        };
      }).toList();

      final datasource = ref.read(foodGroceryRemoteDatasourceProvider);
      final uploadedUrls = <String>[];
      for (final photo in _selectedPhotos) {
        final url = await datasource.uploadOrderIssuePhoto(
          orderId: widget.orderId,
          filePath: photo.path,
        );
        if (url.isNotEmpty) {
          uploadedUrls.add(url);
        }
      }

      await datasource.reportOrderIssue(
            orderId: widget.orderId,
            issueType: _selectedIssueType,
            affectedItems: affectedItems,
            description: description,
            photoUrls: uploadedUrls,
          );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Issue reported to the restaurant/store successfully.',
          ),
          backgroundColor: AppColors.success,
        ),
      );
      context.pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to submit issue: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Widget _supplierFallbackIcon() {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: AppColors.primaryGold.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(
        Icons.storefront_rounded,
        color: AppColors.primaryGold,
        size: 24,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final orderRef = (widget.displayOrderId?.isNotEmpty == true)
        ? widget.displayOrderId!
        : widget.orderId;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Report an Issue'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? AppColors.cardDark : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                ),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: (widget.supplierImageUrl?.trim().isNotEmpty == true)
                        ? Image.network(
                            widget.supplierImageUrl!.trim(),
                            width: 46,
                            height: 46,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _supplierFallbackIcon(),
                          )
                        : _supplierFallbackIcon(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.supplierName ?? 'Restaurant / Store',
                          style: AppTextStyles.titleSmall.copyWith(
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? AppColors.textPrimary
                                : AppColors.textPrimaryLight,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Order $orderRef',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: isDark
                                ? AppColors.textSecondary
                                : AppColors.textSecondaryLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'What went wrong?',
              style: AppTextStyles.titleSmall.copyWith(
                fontWeight: FontWeight.w700,
                color: isDark
                    ? AppColors.textPrimary
                    : AppColors.textPrimaryLight,
              ),
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                const spacing = 10.0;
                final itemWidth = (constraints.maxWidth - spacing) / 2;
                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: List.generate(_issueTypes.length, (index) {
                    final type = _issueTypes[index];
                    final val = type['value'] as String;
                    final label = type['label'] as String;
                    final icon = type['icon'] as IconData;
                    final selected = _selectedIssueType == val;
                    final isLastOdd = index == _issueTypes.length - 1 &&
                        _issueTypes.length.isOdd;
                    return InkWell(
                      onTap: () => setState(() => _selectedIssueType = val),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: isLastOdd ? constraints.maxWidth : itemWidth,
                        height: 46,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primaryGold
                              : (isDark ? AppColors.cardDark : Colors.white),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected
                                ? AppColors.primaryGold
                                : (isDark
                                    ? AppColors.borderDark
                                    : AppColors.borderLight),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: isLastOdd
                              ? MainAxisAlignment.center
                              : MainAxisAlignment.start,
                          children: [
                            Icon(
                              icon,
                              size: 18,
                              color: selected
                                  ? AppColors.backgroundDark
                                  : AppColors.primaryGold,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: isLastOdd ? 0 : 1,
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodySmall.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: selected
                                      ? AppColors.backgroundDark
                                      : (isDark
                                          ? AppColors.textPrimary
                                          : AppColors.textPrimaryLight),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
            if (widget.items.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                'Which items had an issue? (Optional)',
                style: AppTextStyles.titleSmall.copyWith(
                  fontWeight: FontWeight.w700,
                  color: isDark
                      ? AppColors.textPrimary
                      : AppColors.textPrimaryLight,
                ),
              ),
              const SizedBox(height: 8),
              Material(
                color: isDark ? AppColors.cardDark : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color:
                        isDark ? AppColors.borderDark : AppColors.borderLight,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: List.generate(widget.items.length, (idx) {
                    final item = widget.items[idx];
                    final name = item['name']?.toString() ?? 'Item';
                    final qty = (item['quantity'] as num?)?.toInt() ?? 1;
                    final checked = _selectedItemIndices.contains(idx);
                    return CheckboxListTile(
                      value: checked,
                      activeColor: AppColors.primaryGold,
                      checkColor: AppColors.backgroundDark,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(
                        '${qty}x $name',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: isDark
                              ? AppColors.textPrimary
                              : AppColors.textPrimaryLight,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      onChanged: (val) {
                        setState(() {
                          if (val == true) {
                            _selectedItemIndices.add(idx);
                          } else {
                            _selectedItemIndices.remove(idx);
                          }
                        });
                      },
                    );
                  }),
                ),
              ),
            ],
            const SizedBox(height: 20),
            Text(
              'Describe the issue',
              style: AppTextStyles.titleSmall.copyWith(
                fontWeight: FontWeight.w700,
                color: isDark
                    ? AppColors.textPrimary
                    : AppColors.textPrimaryLight,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _descriptionController,
              maxLines: 4,
              maxLength: 500,
              decoration: InputDecoration(
                hintText:
                    'Share details about the item issue so the restaurant/store can review it...',
                filled: true,
                fillColor: isDark ? AppColors.cardDark : Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color:
                        isDark ? AppColors.borderDark : AppColors.borderLight,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color:
                        isDark ? AppColors.borderDark : AppColors.borderLight,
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
            ),
            const SizedBox(height: 16),
            Text(
              'Attach Photos (Optional)',
              style: AppTextStyles.titleSmall.copyWith(
                fontWeight: FontWeight.w700,
                color: isDark
                    ? AppColors.textPrimary
                    : AppColors.textPrimaryLight,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Take up to 4 live photos of the item or packaging issue if needed.',
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark
                    ? AppColors.textSecondary
                    : AppColors.textSecondaryLight,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                ...List.generate(_selectedPhotos.length, (idx) {
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(
                          File(_selectedPhotos[idx].path),
                          width: 78,
                          height: 78,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: -6,
                        right: -6,
                        child: GestureDetector(
                          onTap: _isSubmitting
                              ? null
                              : () => setState(
                                    () => _selectedPhotos.removeAt(idx),
                                  ),
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: const BoxDecoration(
                              color: AppColors.error,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }),
                if (_selectedPhotos.length < 4)
                  GestureDetector(
                    onTap: _isSubmitting ? null : _captureLivePhoto,
                    child: Container(
                      width: 78,
                      height: 78,
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.cardDark : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.primaryGold.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.camera_alt_outlined,
                            color: AppColors.primaryGold,
                            size: 24,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Take Photo',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.primaryGold,
                              fontWeight: FontWeight.w600,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          child: SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _submitIssue,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGold,
                foregroundColor: AppColors.backgroundDark,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: AppColors.backgroundDark,
                      ),
                    )
                  : const Text(
                      'Submit Issue',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
