import 'package:car_shop/core/localization/app_localizations.dart';
import 'package:car_shop/core/localization/locale_provider.dart';
import 'package:car_shop/core/theme/app_theme.dart';
import 'package:car_shop/features/incentive/presentation/providers/incentive_providers.dart';
import 'package:car_shop/features/wallet/presentation/providers/wallet_providers.dart';
import 'package:car_shop/features/requests/presentation/providers/requests_providers.dart';
import 'package:car_shop/features/requests/presentation/widgets/request_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  /// Callback to switch to the "My Offers" or "Accepted" tab from parent.
  static void Function(int index)? onSwitchTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestsAsync = ref.watch(allRequestsProvider);
    final offersAsync = ref.watch(workerOffersProvider);
    final pendingCount = ref.watch(pendingOffersCountProvider);
    final acceptedCount = ref.watch(acceptedOffersCountProvider);
    final lang = ref.watch(localeProvider).languageCode;
    final theme = Theme.of(context);

    return CustomScrollView(
      slivers: [
        // Dashboard cards
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: _StatCard(
                    title: AppLocalizations.t('pending_offers', lang),
                    count: pendingCount,
                    icon: Icons.hourglass_bottom,
                    color: Colors.orange,
                    onTap: () => onSwitchTab?.call(1),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    title: AppLocalizations.t('accepted_offers', lang),
                    count: acceptedCount,
                    icon: Icons.check_circle,
                    color: Colors.green,
                    onTap: () => onSwitchTab?.call(2),
                  ),
                ),
              ],
            ),
          ),
        ),
        // Wallet Banner
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: _WalletBanner(lang: lang),
          ),
        ),
        // Incentive Program Banner
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: _IncentiveBanner(lang: lang),
          ),
        ),
        // Section title
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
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
                  AppLocalizations.t('customer_requests', lang),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
        // Requests list
        requestsAsync.when(
          data: (allRequests) {
            // Only hide requests the worker has a PENDING offer on.
            // Rejected offers let the request reappear so a new offer can be sent.
            final pendingOfferedIds = offersAsync.valueOrNull
                    ?.where((o) => o.status == 'pending')
                    .map((o) => o.requestId)
                    .toSet() ??
                {};
            final available = allRequests
                .where((r) => !pendingOfferedIds.contains(r.id))
                .toList();

            if (available.isEmpty) {
              return SliverFillRemaining(
                child: _EmptyState(
                  icon: Icons.check_circle_outline,
                  message: AppLocalizations.t('all_handled', lang),
                ),
              );
            }
            return SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList.separated(
                itemCount: available.length,
                separatorBuilder: (_, i) => const SizedBox(height: 12),
                itemBuilder: (_, i) => RequestCard(
                  request: available[i],
                  onTap: () => context.push(
                    '/submit-offer',
                    extra: available[i],
                  ),
                ),
              ),
            );
          },
          loading: () => const SliverFillRemaining(
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => SliverFillRemaining(
            child: Center(
              child: Text('Error: $e',
                  style: const TextStyle(color: AppTheme.errorColor)),
            ),
          ),
        ),
        // Bottom padding
        const SliverToBoxAdapter(child: SizedBox(height: 16)),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final int count;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _StatCard({
    required this.title,
    required this.count,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: AppTheme.cardDecorationColored(color),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.20),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, color: Colors.white, size: 18),
            ),
            const SizedBox(height: 10),
            Text(
              '$count',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.w800,
                height: 1,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;

  const _EmptyState({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: theme.colorScheme.outlineVariant),
          const SizedBox(height: 12),
          Text(
            message,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _IncentiveBanner extends ConsumerWidget {
  final String lang;

  const _IncentiveBanner({required this.lang});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final salesAsync = ref.watch(unclaimedSalesProvider);
    final salesCount = salesAsync.valueOrNull?.length ?? 0;
    final progress =
        (salesCount / incentiveMinSales).clamp(0.0, 1.0);
    final canRequest = salesCount >= incentiveMinSales;

    return GestureDetector(
      onTap: () => context.push('/incentive'),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: canRequest
                ? [const Color(0xFF388E3C), const Color(0xFF66BB6A)]
                : [const Color(0xFF1A237E), const Color(0xFF3949AB)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: (canRequest
                      ? const Color(0xFF388E3C)
                      : AppTheme.primaryColor)
                  .withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Trophy icon
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                canRequest
                    ? Icons.emoji_events
                    : Icons.emoji_events_outlined,
                color: Colors.amber,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            // Text & progress
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.t('incentive_program', lang),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    canRequest
                        ? AppLocalizations.t('incentive_ready', lang)
                        : '$salesCount / $incentiveMinSales ${AppLocalizations.t('sales', lang)}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Progress bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 6,
                      backgroundColor:
                          Colors.white.withValues(alpha: 0.2),
                      valueColor: AlwaysStoppedAnimation(
                        canRequest ? Colors.amber : Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.arrow_forward_ios,
              color: Colors.white.withValues(alpha: 0.7),
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}

class _WalletBanner extends ConsumerWidget {
  final String lang;

  const _WalletBanner({required this.lang});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final walletAsync = ref.watch(walletDataProvider);
    final balance = walletAsync.valueOrNull?.totalBalance ?? 0.0;

    return GestureDetector(
      onTap: () => context.push('/wallet'),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0D47A1), Color(0xFF1976D2)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0D47A1).withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.account_balance_wallet,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.t('wallet', lang),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${balance.toStringAsFixed(0)} ${AppLocalizations.t('currency', lang)}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: Colors.white.withValues(alpha: 0.7),
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}
