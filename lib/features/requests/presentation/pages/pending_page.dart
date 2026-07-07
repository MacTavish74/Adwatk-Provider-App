import 'package:car_shop/core/localization/app_localizations.dart';
import 'package:car_shop/core/localization/locale_provider.dart';
import 'package:car_shop/core/theme/app_theme.dart';
import 'package:car_shop/features/requests/data/models/offer_model.dart';
import 'package:car_shop/features/requests/presentation/providers/requests_providers.dart';
import 'package:car_shop/features/requests/presentation/widgets/offer_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PendingPage extends ConsumerWidget {
  const PendingPage({super.key});

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    OfferModel offer,
    String lang,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(AppLocalizations.t('delete_offer', lang)),
        content: Text(AppLocalizations.t('delete_offer_confirm', lang)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppLocalizations.t('cancel', lang)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(AppLocalizations.t('delete', lang)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(requestsRepositoryProvider).deleteOffer(offer.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offers = ref.watch(workerOffersProvider);
    final lang = ref.watch(localeProvider).languageCode;
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
                AppLocalizations.t('my_offers', lang),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: offers.when(
              data: (list) {
                final pending =
                    list.where((o) => o.status == 'pending').toList();
                if (pending.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.local_offer_outlined,
                          size: 64,
                          color: theme.colorScheme.outlineVariant,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          AppLocalizations.t('no_pending_offers', lang),
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return ListView.separated(
                  itemCount: pending.length,
                  separatorBuilder: (_, index) => const SizedBox(height: 14),
                  itemBuilder: (_, i) => OfferCard(
                    offer: pending[i],
                    onDelete: () => _confirmDelete(context, ref, pending[i], lang),
                  ),
                );
              },
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
    );
  }
}
