import 'package:car_shop/core/localization/app_localizations.dart';
import 'package:car_shop/core/localization/locale_provider.dart';
import 'package:car_shop/core/theme/app_theme.dart';
import 'package:car_shop/features/auth/presentation/providers/auth_providers.dart';
import 'package:car_shop/features/incentive/presentation/providers/incentive_providers.dart';
import 'package:car_shop/features/wallet/presentation/providers/wallet_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class IncentiveScreen extends ConsumerStatefulWidget {
  const IncentiveScreen({super.key});

  @override
  ConsumerState<IncentiveScreen> createState() => _IncentiveScreenState();
}

class _IncentiveScreenState extends ConsumerState<IncentiveScreen>
    with SingleTickerProviderStateMixin {
  bool _requesting = false;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _requestPayment(
    List<Map<String, dynamic>> sales,
    String workerId,
    String shopName,
    String lang,
    double incentivePercent,
  ) async {
    setState(() => _requesting = true);
    try {
      final totalAppCommission = sales.fold<double>(
        0.0,
        (sum, s) => sum + ((s['appCommission'] as num?)?.toDouble() ?? 0.0),
      );
      final incentiveAmount = totalAppCommission * (incentivePercent / 100);
      final docIds = sales.map((s) => s['docId'] as String).toList();

      final repo = ref.read(incentiveRepositoryProvider);
      await repo.requestIncentivePayment(
        workerId: workerId,
        shopName: shopName,
        salesCount: sales.length,
        totalAppCommission: totalAppCommission,
        incentiveAmount: incentiveAmount,
        incentivePercent: incentivePercent,
        commissionDocIds: docIds,
      );

      // Add incentive amount to wallet
      final walletRepo = ref.read(walletRepositoryProvider);
      await walletRepo.addIncentiveToWallet(
        workerId: workerId,
        amount: incentiveAmount,
      );

      // Refresh wallet data
      ref.invalidate(walletDataProvider);

      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            icon: Icon(Icons.celebration,
                color: Colors.amber.shade700, size: 64),
            title: Text(
              AppLocalizations.t('incentive_request_sent', lang),
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            content: Text(
              AppLocalizations.t('incentive_request_message', lang),
              textAlign: TextAlign.center,
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(AppLocalizations.t('ok', lang)),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _requesting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(localeProvider).languageCode;
    final theme = Theme.of(context);
    final salesAsync = ref.watch(unclaimedSalesProvider);
    final incentivePercent = ref.watch(appCommissionProvider).valueOrNull ?? 0.0;
    final authState = ref.watch(authNotifierProvider);
    final workerId = authState.user?.uid ?? '';
    final shopName = authState.user?.shopName ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.t('incentive_program', lang)),
      ),
      body: salesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (sales) {
          final salesCount = sales.length;
          final canRequest = salesCount >= incentiveMinSales;
          final totalAppCommission = sales.fold<double>(
            0.0,
            (sum, s) =>
                sum + ((s['appCommission'] as num?)?.toDouble() ?? 0.0),
          );
          final incentiveAmountVal =
              totalAppCommission * (incentivePercent / 100);
          final progress =
              (salesCount / incentiveMinSales).clamp(0.0, 1.0);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Hero trophy section
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1A237E), Color(0xFF3949AB)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryColor.withValues(alpha: 0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      ScaleTransition(
                        scale: _pulseAnimation,
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            canRequest
                                ? Icons.emoji_events
                                : Icons.emoji_events_outlined,
                            size: 64,
                            color: canRequest
                                ? Colors.amber
                                : Colors.white70,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        AppLocalizations.t('incentive_program', lang),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Text(
                          '${AppLocalizations.t('incentive_description_prefix', lang)} ${incentivePercent.toStringAsFixed(0)}% ${AppLocalizations.t('incentive_description_suffix', lang)}',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.white70,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Progress card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: AppTheme.cardDecoration,
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.trending_up,
                              color: AppTheme.primaryColor, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            AppLocalizations.t('your_progress', lang),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      // Circular progress
                      SizedBox(
                        width: 140,
                        height: 140,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 140,
                              height: 140,
                              child: CircularProgressIndicator(
                                value: progress,
                                strokeWidth: 12,
                                backgroundColor: Colors.grey.shade200,
                                valueColor: AlwaysStoppedAnimation(
                                  canRequest
                                      ? Colors.green
                                      : AppTheme.primaryColor,
                                ),
                                strokeCap: StrokeCap.round,
                              ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '$salesCount',
                                  style: theme.textTheme.headlineLarge
                                      ?.copyWith(
                                    fontWeight: FontWeight.w900,
                                    color: canRequest
                                        ? Colors.green
                                        : AppTheme.primaryColor,
                                  ),
                                ),
                                Text(
                                  '/ $incentiveMinSales',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        canRequest
                            ? AppLocalizations.t('goal_reached', lang)
                            : '${AppLocalizations.t('sales_remaining', lang)}: ${incentiveMinSales - salesCount}',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: canRequest
                              ? Colors.green.shade700
                              : AppTheme.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Earnings breakdown card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: AppTheme.cardDecoration,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.account_balance_wallet_outlined,
                              color: AppTheme.primaryColor, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            AppLocalizations.t('earnings_breakdown', lang),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _InfoRow(
                        label: AppLocalizations.t('completed_sales', lang),
                        value: '$salesCount',
                        icon: Icons.shopping_cart_outlined,
                      ),
                      const Divider(height: 20),
                      _InfoRow(
                        label: AppLocalizations.t('total_app_commission', lang),
                        value:
                            '${totalAppCommission.toStringAsFixed(0)} ${AppLocalizations.t('currency', lang)}',
                        icon: Icons.receipt_long_outlined,
                      ),
                      const Divider(height: 20),
                      _InfoRow(
                        label: '${AppLocalizations.t('your_incentive_label', lang)} (${incentivePercent.toStringAsFixed(0)}%)',
                        value:
                            '${incentiveAmountVal.toStringAsFixed(0)} ${AppLocalizations.t('currency', lang)}',
                        icon: Icons.stars_outlined,
                        valueColor: canRequest ? Colors.green.shade700 : null,
                        bold: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // How it works card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.amber.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.lightbulb_outline,
                              color: Colors.amber.shade800, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            AppLocalizations.t('how_it_works', lang),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.amber.shade900,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _StepItem(
                        number: '1',
                        text: AppLocalizations.t('step_1', lang),
                      ),
                      const SizedBox(height: 8),
                      _StepItem(
                        number: '2',
                        text: '${AppLocalizations.t('step_2_prefix', lang)} ${incentivePercent.toStringAsFixed(0)}% ${AppLocalizations.t('step_2_suffix', lang)}',
                      ),
                      const SizedBox(height: 8),
                      _StepItem(
                        number: '3',
                        text: AppLocalizations.t('step_3', lang),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // Request Payment button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed:
                        canRequest && !_requesting
                            ? () => _requestPayment(
                                sales, workerId, shopName, lang, incentivePercent)
                            : null,
                    icon: _requesting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.payment, size: 22),
                    label: Text(
                      AppLocalizations.t('request_payment', lang),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          canRequest ? Colors.green.shade700 : Colors.grey,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: canRequest ? 4 : 0,
                    ),
                  ),
                ),
                if (!canRequest)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      AppLocalizations.t('sell_more_to_unlock', lang),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? valueColor;
  final bool bold;

  const _InfoRow({
    required this.label,
    required this.value,
    required this.icon,
    this.valueColor,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 18, color: AppTheme.textSecondary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodyLarge?.copyWith(
            fontWeight: bold ? FontWeight.bold : FontWeight.w600,
            color: valueColor ?? AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _StepItem extends StatelessWidget {
  final String number;
  final String text;

  const _StepItem({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: Colors.amber.shade700,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            number,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.amber.shade900,
                height: 1.4,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
