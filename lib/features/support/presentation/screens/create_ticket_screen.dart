import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/router/route_names.dart';
import '../../../history/data/models/ride_history_item.dart';
import '../../../history/presentation/providers/history_providers.dart';
import '../../data/models/create_ticket_request.dart';
import '../providers/support_providers.dart';

class CreateTicketScreen extends ConsumerStatefulWidget {
  final String? rideId;
  const CreateTicketScreen({super.key, this.rideId});

  @override
  ConsumerState<CreateTicketScreen> createState() => _CreateTicketScreenState();
}

class _CreateTicketScreenState extends ConsumerState<CreateTicketScreen> {
  late String _selectedServiceType;
  String? _selectedCategory;
  final _bookingRefController = TextEditingController();
  final _subjectController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedServiceType =
        widget.rideId != null ? 'CAB_BOOKING' : 'GENERAL';
  }

  @override
  void dispose() {
    _bookingRefController.dispose();
    _subjectController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  bool get _isFormValid =>
      _selectedCategory != null &&
      _subjectController.text.trim().isNotEmpty &&
      _descriptionController.text.trim().isNotEmpty;

  String _referenceLabelForService(String serviceType) {
    switch (serviceType) {
      case 'CAB_BOOKING':
        return 'Ride ID (Optional)';
      case 'CAR_RENTAL':
      case 'BIKE_RENTAL':
        return 'Booking ID (Optional)';
      case 'QUICK_SERVICE':
      case 'AIRPORT_TRANSFER':
        return 'Service ID (Optional)';
      case 'FOOD_GROCERY':
        return 'Order ID (Optional)';
      default:
        return 'Booking / Order Reference (Optional)';
    }
  }

  String _referenceHintForService(String serviceType) {
    switch (serviceType) {
      case 'CAB_BOOKING':
        return 'e.g., GZ-CAB-2DB6AE26';
      case 'CAR_RENTAL':
      case 'BIKE_RENTAL':
        return 'e.g., GZ-BKG-1234ABCD';
      case 'QUICK_SERVICE':
        return 'e.g., GZ-QS-1234ABCD';
      case 'AIRPORT_TRANSFER':
        return 'e.g., GZ-TRF-1234ABCD';
      case 'FOOD_GROCERY':
        return 'e.g., GZ-FG-8A1A4250';
      default:
        return 'e.g., Reference ID';
    }
  }

  String _summaryHintForService(String serviceType) {
    switch (serviceType) {
      case 'CAB_BOOKING':
        return 'e.g., Driver took a wrong route';
      case 'CAR_RENTAL':
        return 'e.g., Issue with car handover or condition';
      case 'BIKE_RENTAL':
        return 'e.g., Issue with bike handover or condition';
      case 'QUICK_SERVICE':
        return 'e.g., Technician arrived late or service issue';
      case 'AIRPORT_TRANSFER':
        return 'e.g., Pickup delay or transfer issue';
      case 'FOOD_GROCERY':
        return 'e.g., Missing item or late delivery';
      default:
        return 'e.g., App issue or account question';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Try to find linked ride data
    RideHistoryItem? linkedRide;
    if (widget.rideId != null) {
      final historyState = ref.watch(rideHistoryProvider);
      final match =
          historyState.rides.where((r) => r.id == widget.rideId);
      if (match.isNotEmpty) linkedRide = match.first;
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ── Header ─────────────────────────────────
          SliverToBoxAdapter(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFD4A843), Color(0xFFF5C518)],
                ),
                borderRadius:
                    BorderRadius.vertical(bottom: Radius.circular(24)),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 20, 20),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => context.pop(),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.backgroundDark
                                .withOpacity(0.15),
                          ),
                          child: const Icon(Icons.arrow_back,
                              color: AppColors.backgroundDark, size: 20),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Report an Issue',
                        style: AppTextStyles.headlineSmall.copyWith(
                          color: AppColors.backgroundDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ── Form ───────────────────────────────────
          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Linked ride card
                if (linkedRide != null) ...[
                  _linkedRideCard(linkedRide),
                  const SizedBox(height: 20),
                ] else if (widget.rideId != null) ...[
                  _minimalRideCard(widget.rideId!),
                  const SizedBox(height: 20),
                ],

                // Service selector
                Text('Which service is this about?',
                    style: AppTextStyles.labelLarge.copyWith(
                        color: isDark
                            ? AppColors.textSecondary
                            : AppColors.textSecondaryLight,
                        fontSize: 13)),
                const SizedBox(height: 8),
                LayoutBuilder(
                  builder: (context, constraints) {
                    const spacing = 10.0;
                    final itemWidth = (constraints.maxWidth - spacing) / 2;
                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: List.generate(_serviceOptions.length, (index) {
                        final svc = _serviceOptions[index];
                        final selected = _selectedServiceType == svc.value;
                        final isLastOdd = index == _serviceOptions.length - 1 &&
                            _serviceOptions.length.isOdd;
                        return InkWell(
                          onTap: widget.rideId != null
                              ? null
                              : () {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    _selectedServiceType = svc.value;
                                    final allowed =
                                        _categoriesForService(svc.value)
                                            .map((c) => c.value)
                                            .toSet();
                                    if (_selectedCategory != null &&
                                        !allowed.contains(_selectedCategory)) {
                                      _selectedCategory = null;
                                    }
                                  });
                                },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: isLastOdd ? constraints.maxWidth : itemWidth,
                            height: 44,
                            padding:
                                const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.primaryGold
                                  : (isDark
                                      ? AppColors.inputDark
                                      : AppColors.surfaceLight),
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
                                  svc.icon,
                                  size: 18,
                                  color: selected
                                      ? AppColors.backgroundDark
                                      : AppColors.primaryGold,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    svc.label,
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
                if (widget.rideId == null &&
                    _selectedServiceType != 'GENERAL') ...[
                  const SizedBox(height: 16),
                  Text(_referenceLabelForService(_selectedServiceType),
                      style: AppTextStyles.labelLarge.copyWith(
                          color: isDark
                              ? AppColors.textSecondary
                              : AppColors.textSecondaryLight,
                          fontSize: 13)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _bookingRefController,
                    maxLength: 100,
                    textCapitalization: TextCapitalization.characters,
                    inputFormatters: [
                      TextInputFormatter.withFunction(
                        (oldValue, newValue) => newValue.copyWith(
                          text: newValue.text.toUpperCase(),
                        ),
                      ),
                    ],
                    style: AppTextStyles.bodyMedium.copyWith(
                        color: isDark
                            ? AppColors.textPrimary
                            : AppColors.textPrimaryLight),
                    decoration: InputDecoration(
                      hintText: _referenceHintForService(_selectedServiceType),
                      hintStyle: AppTextStyles.bodyMedium.copyWith(
                          color: isDark
                              ? AppColors.textMuted
                              : AppColors.textMutedLight),
                      filled: true,
                      fillColor: isDark
                          ? AppColors.inputDark
                          : AppColors.surfaceLight,
                      counterText: '',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                            color: isDark
                                ? AppColors.borderDark
                                : AppColors.borderLight),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                            color: isDark
                                ? AppColors.borderDark
                                : AppColors.borderLight),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            const BorderSide(color: AppColors.primaryGold),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                    ),
                  ),
                ],
                const SizedBox(height: 20),

                // Category selector
                Text("What's this about?",
                    style: AppTextStyles.labelLarge
                        .copyWith(color: isDark ? AppColors.textSecondary : AppColors.textSecondaryLight, fontSize: 13)),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () => _showCategorySheet(context),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.inputDark : AppColors.surfaceLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _selectedCategory != null
                            ? AppColors.primaryGold.withOpacity(0.3)
                            : (isDark ? AppColors.borderDark : AppColors.borderLight),
                      ),
                      boxShadow: isDark
                          ? null
                          : [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.04),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                    ),
                    child: Row(
                      children: [
                        if (_selectedCategory != null) ...[
                          _categoryChip(_selectedCategory!),
                          const Spacer(),
                        ] else
                          Expanded(
                            child: Text(
                              'Select a category',
                              style: AppTextStyles.bodyMedium
                                  .copyWith(color: isDark ? AppColors.textMuted : AppColors.textMutedLight),
                            ),
                          ),
                        Icon(Icons.keyboard_arrow_down,
                            color: isDark ? AppColors.textMuted : AppColors.textMutedLight, size: 22),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Subject
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Brief summary',
                        style: AppTextStyles.labelLarge.copyWith(
                            color: isDark ? AppColors.textSecondary : AppColors.textSecondaryLight, fontSize: 13)),
                    Text(
                      '${_subjectController.text.length}/200',
                      style: AppTextStyles.labelSmall
                          .copyWith(color: isDark ? AppColors.textMuted : AppColors.textMutedLight, fontSize: 10),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _subjectController,
                  maxLength: 200,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) => setState(() {}),
                  style: AppTextStyles.bodyMedium.copyWith(color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight),
                  decoration: InputDecoration(
                    hintText: _summaryHintForService(_selectedServiceType),
                    hintStyle: AppTextStyles.bodyMedium
                        .copyWith(color: isDark ? AppColors.textMuted : AppColors.textMutedLight),
                    filled: true,
                    fillColor: isDark ? AppColors.inputDark : AppColors.surfaceLight,
                    counterText: '',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          BorderSide(color: isDark ? AppColors.borderDark : AppColors.borderLight),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          BorderSide(color: isDark ? AppColors.borderDark : AppColors.borderLight),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          const BorderSide(color: AppColors.primaryGold),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                  ),
                ),
                const SizedBox(height: 20),

                // Description
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Describe your issue',
                        style: AppTextStyles.labelLarge.copyWith(
                            color: isDark ? AppColors.textSecondary : AppColors.textSecondaryLight, fontSize: 13)),
                    Text(
                      '${_descriptionController.text.length}/2000',
                      style: AppTextStyles.labelSmall
                          .copyWith(color: isDark ? AppColors.textMuted : AppColors.textMutedLight, fontSize: 10),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _descriptionController,
                  maxLength: 2000,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) => setState(() {}),
                  style: AppTextStyles.bodyMedium.copyWith(color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight),
                  decoration: InputDecoration(
                    hintText:
                        'Please provide as much detail as possible. Include any relevant information like time, location, or specifics of what happened...',
                    hintStyle: AppTextStyles.bodyMedium
                        .copyWith(color: isDark ? AppColors.textMuted : AppColors.textMutedLight),
                    hintMaxLines: 3,
                    filled: true,
                    fillColor: isDark ? AppColors.inputDark : AppColors.surfaceLight,
                    counterText: '',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          BorderSide(color: isDark ? AppColors.borderDark : AppColors.borderLight),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          BorderSide(color: isDark ? AppColors.borderDark : AppColors.borderLight),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          const BorderSide(color: AppColors.primaryGold),
                    ),
                    contentPadding: const EdgeInsets.all(16),
                  ),
                ),
                const SizedBox(height: 28),

                // Submit button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed:
                        _isFormValid && !_isSubmitting ? _submit : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryGold,
                      foregroundColor: AppColors.backgroundDark,
                      disabledBackgroundColor:
                          AppColors.primaryGold.withOpacity(0.3),
                      padding: EdgeInsets.zero,
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.backgroundDark),
                            )
                          : Text('Submit', style: AppTextStyles.button),
                    ),
                  ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  // ── Linked Ride Card ───────────────────────────────────
  Widget _linkedRideCard(RideHistoryItem ride) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Related Ride',
              style: AppTextStyles.labelSmall
                  .copyWith(color: isDark ? AppColors.textMuted : AppColors.textMutedLight, fontSize: 10)),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.success,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Container(
                      width: 1.5, height: 16, color: isDark ? AppColors.borderDark : AppColors.borderLight),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.error,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ride.pickupAddress,
                        style: AppTextStyles.bodySmall.copyWith(
                            color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 10),
                    Text(ride.dropoffAddress,
                        style: AppTextStyles.bodySmall.copyWith(
                            color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                _formatDate(ride.createdAt),
                style: AppTextStyles.labelSmall
                    .copyWith(color: isDark ? AppColors.textMuted : AppColors.textMutedLight, fontSize: 10),
              ),
              const Spacer(),
              Text(
                '\u20AC${ride.displayFare.toStringAsFixed(2)}',
                style: AppTextStyles.titleSmall
                    .copyWith(color: isDark ? AppColors.primaryGold : AppColors.primaryGoldDark, fontSize: 12),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : AppColors.backgroundLight,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  ride.displayVehicle,
                  style: AppTextStyles.labelSmall
                      .copyWith(fontSize: 9, color: isDark ? AppColors.textMuted : AppColors.textMutedLight),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _minimalRideCard(String rideId) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Row(
        children: [
          Icon(Icons.directions_car,
              color: isDark ? AppColors.textMuted : AppColors.textMutedLight, size: 18),
          const SizedBox(width: 8),
          Text('Related Ride: ',
              style: AppTextStyles.bodySmall
                  .copyWith(color: isDark ? AppColors.textMuted : AppColors.textMutedLight)),
          Expanded(
            child: Text(
                rideId.length > 8 ? '#${rideId.substring(0, 8)}' : '#$rideId',
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall
                    .copyWith(color: AppColors.primaryGold)),
          ),
        ],
      ),
    );
  }

  // ── Category Chip ──────────────────────────────────────
  Widget _categoryChip(String category) {
    final info = _categoryInfo(category);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: info.color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(info.icon, color: info.color, size: 14),
          const SizedBox(width: 6),
          Text(
            info.label,
            style: AppTextStyles.labelSmall.copyWith(
              color: info.color,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  // ── Category Bottom Sheet ──────────────────────────────
  void _showCategorySheet(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text("What's this about?",
                  style: AppTextStyles.headlineSmall.copyWith(
                      color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight)),
              const SizedBox(height: 16),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: _categoriesForService(_selectedServiceType).map((cat) => GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedCategory = cat.value);
                      Navigator.pop(context);
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: _selectedCategory == cat.value
                            ? cat.color.withOpacity(0.08)
                            : (isDark ? AppColors.cardDark : AppColors.cardLight),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _selectedCategory == cat.value
                              ? cat.color.withOpacity(0.3)
                              : (isDark ? AppColors.borderDark : AppColors.borderLight),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: cat.color.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(cat.icon,
                                color: cat.color, size: 18),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(cat.label,
                                    style: AppTextStyles.titleSmall.copyWith(
                                        color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight)),
                                Text(cat.subtitle,
                                    style: AppTextStyles.bodySmall.copyWith(
                                        color: isDark ? AppColors.textMuted : AppColors.textMutedLight,
                                        fontSize: 11)),
                              ],
                            ),
                          ),
                          if (_selectedCategory == cat.value)
                            const Icon(Icons.check_circle,
                                color: AppColors.primaryGold, size: 20),
                        ],
                      ),
                    ),
                  )).toList(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Submit ─────────────────────────────────────────────
  Future<void> _submit() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    HapticFeedback.mediumImpact();
    setState(() => _isSubmitting = true);

    final request = CreateTicketRequest(
      rideId: widget.rideId,
      serviceType: _selectedServiceType,
      bookingReference: _bookingRefController.text.trim().isNotEmpty
          ? _bookingRefController.text.trim()
          : null,
      category: _selectedCategory!,
      subject: _subjectController.text.trim(),
      description: _descriptionController.text.trim(),
    );

    final ticket =
        await ref.read(supportTicketsProvider.notifier).createTicket(request);

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (ticket != null) {
      _showSuccessSheet(ticket.id, ticket.shortId);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Failed to submit ticket. Please try again.',
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  void _showSuccessSheet(String ticketId, String shortId) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.primaryGold.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle,
                    color: AppColors.primaryGold, size: 32),
              ),
              const SizedBox(height: 16),
              Text('Ticket Submitted!',
                  style: AppTextStyles.headlineSmall.copyWith(
                      color: isDark ? AppColors.textPrimary : AppColors.textPrimaryLight)),
              const SizedBox(height: 8),
              Text(
                "We've received your report and will get back to you as soon as possible.",
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium
                    .copyWith(color: isDark ? AppColors.textSecondary : AppColors.textSecondaryLight),
              ),
              const SizedBox(height: 8),
              Text(
                'Ticket #$shortId',
                style: AppTextStyles.titleSmall
                    .copyWith(color: isDark ? AppColors.primaryGold : AppColors.primaryGoldDark),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: 180,
                height: 40,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    context.pop();
                    context.pushNamed(
                      RouteNames.ticketDetail,
                      extra: ticketId,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGold,
                    foregroundColor: AppColors.backgroundDark,
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: Text(
                    'View Ticket',
                    style: AppTextStyles.button.copyWith(fontSize: 14),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  context.pop();
                },
                child: Text('Done',
                    style: AppTextStyles.bodyMedium
                        .copyWith(color: isDark ? AppColors.textMuted : AppColors.textMutedLight)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(String isoDate) {
    try {
      final dt = DateTime.parse(isoDate);
      final months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ];
      return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
    } catch (_) {
      return isoDate;
    }
  }
}

// ── Category Data ────────────────────────────────────────
class _CategoryOption {
  final String value;
  final String label;
  final String subtitle;
  final IconData icon;
  final Color color;
  const _CategoryOption({
    required this.value,
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.color,
  });
}

_CategoryOption _categoryInfo(String category) {
  return _allCategories.firstWhere(
    (c) => c.value == category,
    orElse: () => _allCategories.last,
  );
}

class _ServiceOption {
  final String value;
  final String label;
  final IconData icon;
  const _ServiceOption({
    required this.value,
    required this.label,
    required this.icon,
  });
}

const _serviceOptions = [
  _ServiceOption(value: 'CAB_BOOKING', label: 'Cab Booking', icon: Icons.local_taxi),
  _ServiceOption(value: 'CAR_RENTAL', label: 'Car Rental', icon: Icons.directions_car),
  _ServiceOption(value: 'BIKE_RENTAL', label: 'Bike Rental', icon: Icons.two_wheeler),
  _ServiceOption(value: 'QUICK_SERVICE', label: 'Quick Services', icon: Icons.home_repair_service),
  _ServiceOption(value: 'AIRPORT_TRANSFER', label: 'Airport Transfer', icon: Icons.flight_takeoff),
  _ServiceOption(value: 'FOOD_GROCERY', label: 'Food & Groceries', icon: Icons.shopping_bag),
  _ServiceOption(value: 'GENERAL', label: 'General / App', icon: Icons.support_agent),
];

List<_CategoryOption> _categoriesForService(String serviceType) {
  final Set<String> keys;
  switch (serviceType) {
    case 'CAB_BOOKING':
      keys = {
        'RIDE_ISSUE',
        'DRIVER_BEHAVIOR',
        'LOST_ITEM',
        'SAFETY_CONCERN',
        'PAYMENT_ISSUE',
        'CANCELLATION_REFUND',
        'OTHER',
      };
      break;
    case 'CAR_RENTAL':
    case 'BIKE_RENTAL':
      keys = {
        'BOOKING_ISSUE',
        'VEHICLE_ISSUE',
        'PAYMENT_ISSUE',
        'CANCELLATION_REFUND',
        'SAFETY_CONCERN',
        'LOST_ITEM',
        'OTHER',
      };
      break;
    case 'QUICK_SERVICE':
      keys = {
        'BOOKING_ISSUE',
        'SERVICE_QUALITY',
        'DRIVER_BEHAVIOR',
        'PAYMENT_ISSUE',
        'CANCELLATION_REFUND',
        'SAFETY_CONCERN',
        'OTHER',
      };
      break;
    case 'AIRPORT_TRANSFER':
      keys = {
        'BOOKING_ISSUE',
        'RIDE_ISSUE',
        'DRIVER_BEHAVIOR',
        'LOST_ITEM',
        'PAYMENT_ISSUE',
        'CANCELLATION_REFUND',
        'SAFETY_CONCERN',
        'OTHER',
      };
      break;
    case 'FOOD_GROCERY':
      keys = {
        'ORDER_ISSUE',
        'DELIVERY_ISSUE',
        'PAYMENT_ISSUE',
        'CANCELLATION_REFUND',
        'DRIVER_BEHAVIOR',
        'OTHER',
      };
      break;
    case 'GENERAL':
    default:
      keys = {
        'APP_BUG',
        'ACCOUNT_ISSUE',
        'PAYMENT_ISSUE',
        'SAFETY_CONCERN',
        'OTHER',
      };
      break;
  }
  return _allCategories.where((c) => keys.contains(c.value)).toList();
}

const _allCategories = [
  _CategoryOption(
    value: 'RIDE_ISSUE',
    label: 'Ride Issue',
    subtitle: 'Problems with your ride or route',
    icon: Icons.directions_car,
    color: AppColors.info,
  ),
  _CategoryOption(
    value: 'BOOKING_ISSUE',
    label: 'Booking Issue',
    subtitle: 'Schedule, pickup, or booking details',
    icon: Icons.event_note,
    color: AppColors.info,
  ),
  _CategoryOption(
    value: 'VEHICLE_ISSUE',
    label: 'Vehicle Issue',
    subtitle: 'Condition, cleanliness, or handover issue',
    icon: Icons.car_repair,
    color: AppColors.warning,
  ),
  _CategoryOption(
    value: 'SERVICE_QUALITY',
    label: 'Service Quality',
    subtitle: 'Work quality or technician issue',
    icon: Icons.handyman,
    color: AppColors.primaryGold,
  ),
  _CategoryOption(
    value: 'ORDER_ISSUE',
    label: 'Order Issue',
    subtitle: 'Missing, wrong, or damaged order items',
    icon: Icons.receipt_long,
    color: AppColors.info,
  ),
  _CategoryOption(
    value: 'DELIVERY_ISSUE',
    label: 'Delivery Issue',
    subtitle: 'Late, incomplete, or delivery problem',
    icon: Icons.delivery_dining,
    color: AppColors.warning,
  ),
  _CategoryOption(
    value: 'PAYMENT_ISSUE',
    label: 'Payment Issue',
    subtitle: 'Billing, charges, or GoCoins problem',
    icon: Icons.credit_card,
    color: AppColors.success,
  ),
  _CategoryOption(
    value: 'CANCELLATION_REFUND',
    label: 'Cancellation & Refund',
    subtitle: 'Cancelled booking or pending refund',
    icon: Icons.currency_exchange,
    color: AppColors.success,
  ),
  _CategoryOption(
    value: 'DRIVER_BEHAVIOR',
    label: 'Driver / Partner Behavior',
    subtitle: 'Concerns about driver, courier, or partner',
    icon: Icons.person_off,
    color: AppColors.warning,
  ),
  _CategoryOption(
    value: 'SAFETY_CONCERN',
    label: 'Safety Concern',
    subtitle: 'Safety related issues',
    icon: Icons.shield,
    color: AppColors.error,
  ),
  _CategoryOption(
    value: 'LOST_ITEM',
    label: 'Lost Item',
    subtitle: 'Left something behind',
    icon: Icons.shopping_bag,
    color: Color(0xFFB388FF),
  ),
  _CategoryOption(
    value: 'APP_BUG',
    label: 'App Bug',
    subtitle: "Something isn't working right",
    icon: Icons.bug_report,
    color: AppColors.textSecondary,
  ),
  _CategoryOption(
    value: 'ACCOUNT_ISSUE',
    label: 'Account Issue',
    subtitle: 'Problems with your account',
    icon: Icons.person,
    color: Color(0xFF26A69A),
  ),
  _CategoryOption(
    value: 'OTHER',
    label: 'Other',
    subtitle: 'Anything else',
    icon: Icons.help_outline,
    color: AppColors.textMuted,
  ),
];
