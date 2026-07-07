import 'package:car_shop/core/constants/car_brands.dart';
import 'package:car_shop/core/localization/app_localizations.dart';
import 'package:car_shop/core/localization/locale_provider.dart';
import 'package:car_shop/core/theme/app_theme.dart';
import 'package:car_shop/core/utils/time_ago.dart';
import 'package:car_shop/features/requests/data/models/request_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class RequestCard extends ConsumerWidget {
  final RequestModel request;
  final VoidCallback? onTap;

  const RequestCard({super.key, required this.request, this.onTap});

  String _localizedCarType(String carType, String lang) {
    final normalized = carType.toLowerCase().trim();
    switch (normalized) {
      case 'japanese':
        return AppLocalizations.t('japanese', lang);
      case 'german':
        return AppLocalizations.t('german', lang);
      case 'american':
        return AppLocalizations.t('american', lang);
      case 'korean':
        return AppLocalizations.t('korean', lang);
      case 'french':
        return AppLocalizations.t('french', lang);
      case 'chinese':
        return AppLocalizations.t('chinese', lang);
      default:
        return carType;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final lang = ref.watch(localeProvider).languageCode;

    return Container(
      decoration: AppTheme.cardDecoration,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image section
          SizedBox(
            height: 160,
            width: double.infinity,
            child: request.imageUrl != null
                ? Image.network(
                    request.imageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, e, st) => _imagePlaceholder(lang),
                  )
                : _imagePlaceholder(lang),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title row with time
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        request.partName,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.access_time,
                            size: 13,
                            color: theme.colorScheme.onSurfaceVariant),
                        const SizedBox(width: 3),
                        Text(
                          timeAgo(request.createdAt, lang: lang),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                // Description
                if (request.description.isNotEmpty)
                  Text(
                    request.description,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                const SizedBox(height: 8),
                // VIN + Car Type chips
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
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
                          const Icon(Icons.directions_car_outlined,
                              size: 14, color: AppTheme.primaryColor),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              '${AppLocalizations.t('vin', lang)}: ${request.vin}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppTheme.primaryColor,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (request.carType.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.teal.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          _localizedCarType(request.carType, lang),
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
                const SizedBox(height: 12),
                // Send Offer button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: onTap,
                    icon: const Icon(Icons.send, size: 18),
                    label: Text(AppLocalizations.t('send_offer', lang)),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 42),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _imagePlaceholder(String lang) {
    return Container(
      width: double.infinity,
      height: 160,
      color: Colors.grey.shade100,
      child: Icon(Icons.directions_car_outlined,
          color: Colors.grey.shade400, size: 48),
    );
  }
}
