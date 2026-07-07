import 'package:car_shop/core/constants/car_brands.dart';
import 'package:car_shop/core/localization/app_localizations.dart';
import 'package:car_shop/core/localization/locale_provider.dart';
import 'package:car_shop/core/theme/app_theme.dart';
import 'package:car_shop/features/requests/data/models/request_model.dart';
import 'package:car_shop/features/requests/presentation/providers/requests_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class SubmitOfferScreen extends ConsumerStatefulWidget {
  final RequestModel request;

  const SubmitOfferScreen({super.key, required this.request});

  @override
  ConsumerState<SubmitOfferScreen> createState() => _SubmitOfferScreenState();
}

class _SubmitOfferScreenState extends ConsumerState<SubmitOfferScreen> {
  final _formKey = GlobalKey<FormState>();
  final _priceController = TextEditingController();
  final _warrantyController = TextEditingController();

  String _selectedCondition = 'New';

  static const _conditions = ['New', 'Used', 'Refurbished'];

  String _localizedCondition(String condition, String lang) {
    switch (condition) {
      case 'New':
        return lang == 'ar' ? 'جديدة' : 'New';
      case 'Used':
        return lang == 'ar' ? 'مستعملة' : 'Used';
      case 'Refurbished':
        return lang == 'ar' ? 'مجددة' : 'Refurbished';
      default:
        return condition;
    }
  }

  @override
  void dispose() {
    _priceController.dispose();
    _warrantyController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final lang = ref.read(localeProvider).languageCode;

    final success = await ref.read(offerSubmitProvider.notifier).submit(
          requestId: widget.request.id,
          customerId: widget.request.uid,
          price: double.parse(_priceController.text.trim()),
          condition: _selectedCondition,
          warrantyPeriod: _warrantyController.text.trim(),
        );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.t('offer_submitted', lang)),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
      context.pop();
    } else {
      final error = ref.read(offerSubmitProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error ?? AppLocalizations.t('failed_submit', lang)),
          backgroundColor: AppTheme.errorColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _priceController.addListener(() => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    final offerState = ref.watch(offerSubmitProvider);
    final isLoading = offerState.isLoading;
    final lang = ref.watch(localeProvider).languageCode;
    final theme = Theme.of(context);
    final request = widget.request;
    final commissionAsync = ref.watch(appCommissionProvider);
    final commissionPercent = commissionAsync.valueOrNull ?? 0.0;
    debugPrint('Commission state: $commissionAsync, value: $commissionPercent');

    // Calculate commission breakdown
    final priceText = _priceController.text.trim();
    final price = double.tryParse(priceText);
    final appCommission = price != null ? price * (commissionPercent / 100) : null;
    final totalAfterCommission = price != null ? price - appCommission! : null;

    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.t('submit_offer', lang))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _RequestSummaryCard(request: request, theme: theme, lang: lang),
            const SizedBox(height: 24),
            Row(
              children: [
                Container(
                  width: 4,
                  height: 20,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  AppLocalizations.t('your_offer', lang),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              decoration: AppTheme.cardDecoration,
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _priceController,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      decoration: InputDecoration(
                        labelText: AppLocalizations.t('price_iqd', lang),
                        prefixIcon: const Icon(Icons.payments_outlined),
                        hintText: AppLocalizations.t('price_hint', lang),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppTheme.primaryColor, width: 2),
                        ),
                        errorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppTheme.errorColor),
                        ),
                        focusedErrorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppTheme.errorColor, width: 2),
                        ),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return AppLocalizations.t('price_required', lang);
                        }
                        if (double.tryParse(v.trim()) == null) {
                          return AppLocalizations.t('valid_number', lang);
                        }
                        return null;
                      },
                    ),
                    if (price != null && commissionPercent > 0) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppTheme.primaryColor.withValues(alpha: 0.15),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.info_outline, size: 16, color: theme.colorScheme.error),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '${AppLocalizations.t('app_commission_label', lang)} ${commissionPercent.toStringAsFixed(0)}% = ${appCommission!.toStringAsFixed(0)} ${AppLocalizations.t('currency', lang)}',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.error,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(Icons.check_circle_outline, size: 16, color: Colors.green.shade700),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '${AppLocalizations.t('total_after_commission', lang)} ${totalAfterCommission!.toStringAsFixed(0)} ${AppLocalizations.t('currency', lang)}',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: Colors.green.shade700,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _selectedCondition,
                      decoration: InputDecoration(
                        labelText: AppLocalizations.t('part_condition', lang),
                        prefixIcon: const Icon(Icons.verified_outlined),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppTheme.primaryColor, width: 2),
                        ),
                      ),
                      items: _conditions
                          .map((c) => DropdownMenuItem(
                                value: c,
                                child: Text(_localizedCondition(c, lang)),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedCondition = v);
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _warrantyController,
                      decoration: InputDecoration(
                        labelText: AppLocalizations.t('warranty_period', lang),
                        prefixIcon: const Icon(Icons.security_outlined),
                        hintText: AppLocalizations.t('warranty_hint', lang),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppTheme.primaryColor, width: 2),
                        ),
                        errorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppTheme.errorColor),
                        ),
                        focusedErrorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppTheme.errorColor, width: 2),
                        ),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return AppLocalizations.t('warranty_required', lang);
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: isLoading ? null : _submit,
                      child: isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2),
                            )
                          : Text(AppLocalizations.t('submit_offer', lang)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RequestSummaryCard extends StatelessWidget {
  final RequestModel request;
  final ThemeData theme;
  final String lang;

  const _RequestSummaryCard(
      {required this.request, required this.theme, required this.lang});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.cardDecoration,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (request.imageUrl != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    request.imageUrl!,
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                    errorBuilder: (ctx, err, st) => _placeholder(),
                  ),
                )
              else
                _placeholder(),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.partName,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${AppLocalizations.t('vin', lang)}: ${request.vin}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (request.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              request.description,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          if (request.carType.isNotEmpty || request.carBrand.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (request.carType.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.teal.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      AppLocalizations.t(request.carType, lang),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: Colors.teal,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                if (request.carBrand.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.branding_watermark_outlined,
                            size: 13, color: AppTheme.primaryColor),
                        const SizedBox(width: 4),
                        Text(
                          localizedBrand(request.carBrand, lang),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(Icons.directions_car_outlined,
          color: Colors.grey.shade400, size: 24),
    );
  }
}
