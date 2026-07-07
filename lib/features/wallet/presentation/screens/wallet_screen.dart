import 'package:car_shop/core/localization/app_localizations.dart';
import 'package:car_shop/core/localization/locale_provider.dart';
import 'package:car_shop/core/theme/app_theme.dart';
import 'package:car_shop/features/auth/presentation/providers/auth_providers.dart';
import 'package:car_shop/features/wallet/presentation/providers/wallet_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({super.key});

  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen> {
  void _showWithdrawDialog(double availableBalance, String lang) {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.account_balance, color: AppTheme.primaryColor, size: 24),
            const SizedBox(width: 10),
            Text(AppLocalizations.t('withdraw', lang)),
          ],
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${AppLocalizations.t('available_balance', lang)}: ${availableBalance.toStringAsFixed(0)} ${AppLocalizations.t('currency', lang)}',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: AppLocalizations.t('withdraw_amount', lang),
                  prefixIcon: const Icon(Icons.money),
                  suffixText: AppLocalizations.t('currency', lang),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return AppLocalizations.t('enter_amount', lang);
                  }
                  final amount = double.tryParse(value);
                  if (amount == null || amount <= 0) {
                    return AppLocalizations.t('invalid_amount', lang);
                  }
                  if (amount > availableBalance) {
                    return AppLocalizations.t('amount_exceeds_balance', lang);
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(AppLocalizations.t('cancel', lang)),
          ),
          FilledButton(
            onPressed: () async {
              if (formKey.currentState?.validate() ?? false) {
                final amount = double.parse(controller.text);
                Navigator.of(ctx).pop();
                await _processWithdraw(amount, lang);
              }
            },
            child: Text(AppLocalizations.t('confirm', lang)),
          ),
        ],
      ),
    );
  }

  Future<void> _processWithdraw(double amount, String lang) async {
    try {
      final authState = ref.read(authNotifierProvider);
      final workerId = authState.user?.uid ?? '';
      final shopName = authState.user?.shopName ?? '';

      final repo = ref.read(walletRepositoryProvider);
      await repo.requestWithdrawal(
        workerId: workerId,
        shopName: shopName,
        amount: amount,
      );

      ref.invalidate(walletDataProvider);

      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            icon: Icon(Icons.check_circle, color: Colors.green.shade700, size: 64),
            title: Text(
              AppLocalizations.t('withdraw_success', lang),
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            content: Text(
              AppLocalizations.t('withdraw_success_message', lang),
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
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(localeProvider).languageCode;
    final theme = Theme.of(context);
    final walletAsync = ref.watch(walletDataProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.t('wallet', lang)),
      ),
      body: walletAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (wallet) {
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(walletDataProvider);
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // Total balance hero card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        vertical: 32, horizontal: 24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1A237E), Color(0xFF3949AB)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryColor.withValues(alpha: 0.35),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.account_balance_wallet,
                            size: 40,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          AppLocalizations.t('available_balance', lang),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.white70,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${wallet.availableBalance.toStringAsFixed(0)} ${AppLocalizations.t('currency', lang)}',
                          style: theme.textTheme.headlineLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        if (wallet.pendingWithdraw > 0) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.orange.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${AppLocalizations.t('pending_withdraw', lang)}: ${wallet.pendingWithdraw.toStringAsFixed(0)} ${AppLocalizations.t('currency', lang)}',
                              style: const TextStyle(
                                color: Colors.orangeAccent,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        // Withdraw button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: wallet.availableBalance > 0
                                ? () => _showWithdrawDialog(
                                    wallet.availableBalance, lang)
                                : null,
                            icon: const Icon(Icons.account_balance, size: 20),
                            label: Text(
                              AppLocalizations.t('withdraw', lang),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppTheme.primaryColor,
                              disabledBackgroundColor:
                                  Colors.white.withValues(alpha: 0.3),
                              disabledForegroundColor:
                                  Colors.white.withValues(alpha: 0.5),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Breakdown cards row
                  Row(
                    children: [
                      Expanded(
                        child: _MiniCard(
                          title: AppLocalizations.t('completed_earnings', lang),
                          value:
                              '${wallet.completedEarnings.toStringAsFixed(0)} ${AppLocalizations.t('currency', lang)}',
                          icon: Icons.check_circle,
                          color: Colors.green,
                          subtitle:
                              '${wallet.completedCount} ${AppLocalizations.t('transactions', lang)}',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _MiniCard(
                          title: AppLocalizations.t('pending_earnings', lang),
                          value:
                              '${wallet.pendingEarnings.toStringAsFixed(0)} ${AppLocalizations.t('currency', lang)}',
                          icon: Icons.hourglass_bottom,
                          color: Colors.orange,
                          subtitle:
                              '${wallet.pendingCount} ${AppLocalizations.t('transactions', lang)}',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Withdrawn & Incentive row
                  Row(
                    children: [
                      Expanded(
                        child: _MiniCard(
                          title: AppLocalizations.t('total_withdrawn', lang),
                          value:
                              '${wallet.totalWithdrawn.toStringAsFixed(0)} ${AppLocalizations.t('currency', lang)}',
                          icon: Icons.arrow_downward,
                          color: Colors.red,
                          subtitle: '',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _MiniCard(
                          title: AppLocalizations.t('incentive_earnings', lang),
                          value:
                              '${wallet.incentiveBalance.toStringAsFixed(0)} ${AppLocalizations.t('currency', lang)}',
                          icon: Icons.emoji_events,
                          color: Colors.amber.shade700,
                          subtitle: '',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Info card - how wallet works
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppTheme.primaryColor.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.info_outline,
                                color: AppTheme.primaryColor, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              AppLocalizations.t('wallet_info_title', lang),
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _InfoItem(
                          icon: Icons.local_shipping_outlined,
                          text: AppLocalizations.t('wallet_info_1', lang),
                        ),
                        const SizedBox(height: 8),
                        _InfoItem(
                          icon: Icons.emoji_events_outlined,
                          text: AppLocalizations.t('wallet_info_2', lang),
                        ),
                        const SizedBox(height: 8),
                        _InfoItem(
                          icon: Icons.hourglass_empty,
                          text: AppLocalizations.t('wallet_info_3', lang),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MiniCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final String subtitle;

  const _MiniCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppTheme.textSecondary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoItem({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppTheme.primaryColor.withValues(alpha: 0.7)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppTheme.textSecondary,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
