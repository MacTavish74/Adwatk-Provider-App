import 'package:car_shop/core/localization/app_localizations.dart';
import 'package:car_shop/core/localization/locale_provider.dart';
import 'package:car_shop/core/theme/app_theme.dart';
import 'package:car_shop/core/utils/time_ago.dart';
import 'package:car_shop/features/requests/data/models/offer_model.dart';
import 'package:car_shop/features/requests/presentation/providers/requests_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class OfferCard extends ConsumerWidget {
  final OfferModel offer;
  final VoidCallback? onDelete;

  const OfferCard({super.key, required this.offer, this.onDelete});

  Color _statusColor(String status) {
    switch (status) {
      case 'accepted':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  String _statusLabel(String status, String lang) {
    switch (status) {
      case 'accepted':
        return AppLocalizations.t('accepted_status', lang);
      case 'rejected':
        return AppLocalizations.t('rejected_status', lang);
      default:
        return AppLocalizations.t('awaiting', lang);
    }
  }

  String _localizedCondition(String condition, String lang) {
    switch (condition.toLowerCase()) {
      case 'new':
        return lang == 'ar' ? 'جديدة' : 'New';
      case 'used':
        return lang == 'ar' ? 'مستعملة' : 'Used';
      case 'refurbished':
        return lang == 'ar' ? 'مجددة' : 'Refurbished';
      default:
        return condition;
    }
  }

  String _localizedWarranty(String warranty, String lang) {
    final normalized = warranty.toLowerCase().trim();
    if (lang == 'ar') {
      if (normalized.contains('month') || normalized.contains('months')) {
        return warranty.replaceAll(RegExp(r'months?', caseSensitive: false), 'أشهر');
      }
      if (normalized.contains('year') || normalized.contains('years')) {
        return warranty.replaceAll(RegExp(r'years?', caseSensitive: false), 'سنة');
      }
      if (normalized.contains('no') || normalized.contains('none')) {
        return 'بدون كفالة';
      }
      return warranty;
    }
    return warranty;
  }

  String _localizedPrice(double price, String lang) {
    if (lang == 'ar') {
      final arabicNumerals = {'0': '٠', '1': '١', '2': '٢', '3': '٣', '4': '٤', '5': '٥', '6': '٦', '7': '٧', '8': '٨', '9': '٩', '.': '.'};
      final priceStr = price.toStringAsFixed(2);
      return priceStr.split('').map((char) => arabicNumerals[char] ?? char).join();
    }
    return price.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestAsync = ref.watch(requestByIdProvider(offer.requestId));
    final lang = ref.watch(localeProvider).languageCode;
    final theme = Theme.of(context);

    return Container(
      decoration: AppTheme.cardDecoration,
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 5,
              decoration: BoxDecoration(
                color: _statusColor(offer.status),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(18),
                  bottomLeft: Radius.circular(18),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
            // Request info (part name + image)
            requestAsync.when(
              data: (request) {
                if (request == null) return const SizedBox.shrink();
                return Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: request.imageUrl != null
                          ? Image.network(
                              request.imageUrl!,
                              width: 44,
                              height: 44,
                              fit: BoxFit.cover,
                              errorBuilder: (_, e, st) =>
                                  _miniPlaceholder(),
                            )
                          : _miniPlaceholder(),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            request.partName,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${AppLocalizations.t('vin', lang)}: ${request.vin}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppTheme.primaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _statusColor(offer.status)
                            .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _statusLabel(offer.status, lang),
                        style: TextStyle(
                          color: _statusColor(offer.status),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (offer.status == 'pending' && onDelete != null) ...[
                      const SizedBox(width: 6),
                      SizedBox(
                        width: 28,
                        height: 28,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.delete_outline,
                              size: 18, color: Colors.red),
                          onPressed: onDelete,
                          tooltip: AppLocalizations.t('delete_offer', lang),
                        ),
                      ),
                    ],
                  ],
                );
              },
              loading: () => const SizedBox(
                height: 44,
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
              error: (e, _) => const SizedBox.shrink(),
            ),
            const SizedBox(height: 14),
            Divider(height: 1, color: theme.colorScheme.outlineVariant),
            const SizedBox(height: 14),
            // Details
            _DetailRow(
              icon: Icons.payments_outlined,
              label: AppLocalizations.t('price', lang),
              value: '${_localizedPrice(offer.price, lang)} ${AppLocalizations.t('currency', lang)}',
              valueColor: Colors.green.shade700,
              theme: theme,
            ),
            const SizedBox(height: 10),
            _DetailRow(
              icon: Icons.verified_outlined,
              label: AppLocalizations.t('condition', lang),
              value: _localizedCondition(offer.condition, lang),
              theme: theme,
            ),
            const SizedBox(height: 10),
            _DetailRow(
              icon: Icons.shield_outlined,
              label: AppLocalizations.t('warranty', lang),
              value: _localizedWarranty(offer.warrantyPeriod, lang),
              theme: theme,
            ),
            const SizedBox(height: 10),
            _DetailRow(
              icon: Icons.access_time_outlined,
              label: AppLocalizations.t('submitted', lang),
              value: timeAgo(offer.createdAt, lang: lang),
              theme: theme,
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

  Widget _miniPlaceholder() {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(Icons.directions_car_outlined,
          color: Colors.grey.shade400, size: 24),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  final ThemeData theme;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppTheme.primaryColor),
        const SizedBox(width: 8),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
