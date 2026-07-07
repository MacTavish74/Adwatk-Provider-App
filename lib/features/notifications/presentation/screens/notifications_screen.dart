import 'package:car_shop/core/localization/app_localizations.dart';
import 'package:car_shop/core/localization/locale_provider.dart';
import 'package:car_shop/core/theme/app_theme.dart';
import 'package:car_shop/core/utils/time_ago.dart';
import 'package:car_shop/features/auth/presentation/providers/auth_providers.dart';
import 'package:car_shop/features/notifications/data/models/notification_model.dart';
import 'package:car_shop/features/notifications/presentation/providers/notification_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(workerNotificationsProvider);
    final lang = ref.watch(localeProvider).languageCode;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.t('notifications', lang)),
        actions: [
          TextButton(
            onPressed: () {
              final uid =
                  ref.read(authNotifierProvider).user?.uid;
              if (uid != null) {
                ref
                    .read(notificationRepositoryProvider)
                    .markAllAsRead(uid);
              }
            },
            child: Text(
              AppLocalizations.t('mark_all_read', lang),
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
      body: notificationsAsync.when(
        data: (notifications) {
          if (notifications.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.notifications_none,
                      size: 64, color: theme.colorScheme.outlineVariant),
                  const SizedBox(height: 12),
                  Text(
                    AppLocalizations.t('no_notifications', lang),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            itemCount: notifications.length,
            separatorBuilder: (_, i) => const SizedBox(height: 10),
            itemBuilder: (_, i) => _NotificationTile(
              notification: notifications[i],
              lang: lang,
              onTap: () {
                if (!notifications[i].read) {
                  final uid =
                      ref.read(authNotifierProvider).user?.uid;
                  if (uid != null) {
                    ref
                        .read(notificationRepositoryProvider)
                        .markAsRead(uid, notifications[i].id);
                  }
                }
              },
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('${AppLocalizations.t('error', lang)}: $e')),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final WorkerNotificationModel notification;
  final String lang;
  final VoidCallback onTap;

  const _NotificationTile({required this.notification, required this.lang, required this.onTap});

  IconData _iconForType(String type) {
    switch (type) {
      case 'new_request':
        return Icons.assignment_outlined;
      case 'offer_accepted':
        return Icons.check_circle_outline;
      case 'offer_rejected':
        return Icons.cancel_outlined;
      default:
        return Icons.notifications_outlined;
    }
  }

  String _getLocalizedTitle(String lang) {
    // For old notifications without data fields, try to parse English messages
    if (notification.partName == null && notification.shopName == null) {
      if (lang == 'ar') {
        final title = notification.title;
        if (title.startsWith('New Request:')) {
          final partName = title.replaceFirst('New Request:', '').trim();
          return '${AppLocalizations.t('new_request', lang)}: $partName';
        }
        if (title.contains('accepted') || title.contains('Accepted')) {
          return AppLocalizations.t('offer_accepted', lang);
        }
        if (title.contains('rejected') || title.contains('declined') || title.contains('Rejected') || title.contains('Declined')) {
          return AppLocalizations.t('offer_rejected', lang);
        }
        if (title.contains('Offer Update') || title.contains('offer update')) {
          return AppLocalizations.t('offer_update', lang);
        }
      }
      return notification.title;
    }

    switch (notification.type) {
      case 'new_request':
        final partName = notification.partName ?? '';
        if (partName.isNotEmpty) {
          return '${AppLocalizations.t('new_request', lang)}: $partName';
        }
        return AppLocalizations.t('new_request', lang);
      case 'offer_accepted':
        return AppLocalizations.t('offer_accepted', lang);
      case 'offer_rejected':
        return AppLocalizations.t('offer_rejected', lang);
      default:
        return notification.title;
    }
  }

  String _getLocalizedBody(String lang) {
    // For old notifications without data fields, try to parse English messages
    if (notification.partName == null && notification.shopName == null) {
      if (lang == 'ar') {
        final body = notification.body;
        // Handle "A customer is looking for X"
        if (body.startsWith('A customer is looking for')) {
          final partName = body.replaceFirst('A customer is looking for', '').trim();
          return '${AppLocalizations.t('customer_looking_for', lang)} $partName';
        }
        // Handle "Your offer of X DA has been accepted."
        final acceptedMatch = RegExp(r'Your offer of (.+?) (?:DA |IQD )?has been accepted').firstMatch(body);
        if (acceptedMatch != null) {
          final price = acceptedMatch.group(1) ?? '';
          return AppLocalizations.t('offer_accepted_body', lang).replaceAll('{price}', price);
        }
        // Handle "Your offer of X DA was declined (another offer was accepted)."
        final rejectedOtherMatch = RegExp(r'Your offer of (.+?) (?:DA |IQD )?was declined \(another').firstMatch(body);
        if (rejectedOtherMatch != null) {
          final price = rejectedOtherMatch.group(1) ?? '';
          return AppLocalizations.t('offer_rejected_other_body', lang).replaceAll('{price}', price);
        }
        // Handle "Your offer of X DA was declined."
        final rejectedMatch = RegExp(r'Your offer of (.+?) (?:DA |IQD )?was declined').firstMatch(body);
        if (rejectedMatch != null) {
          final price = rejectedMatch.group(1) ?? '';
          return AppLocalizations.t('offer_rejected_body', lang).replaceAll('{price}', price);
        }
        // Handle "Offer Update" or similar generic
        if (body.contains('offer') || body.contains('Offer')) {
          return AppLocalizations.t('offer_update', lang);
        }
      }
      return notification.body;
    }

    switch (notification.type) {
      case 'new_request':
        final partName = notification.partName ?? '';
        final description = notification.description ?? '';
        if (description.isNotEmpty) return description;
        return '${AppLocalizations.t('customer_looking_for', lang)} $partName';
      case 'offer_accepted':
        final shopName = notification.shopName ?? '';
        if (shopName.isNotEmpty) {
          if (lang == 'ar') return 'من قبل $shopName';
          return 'by $shopName';
        }
        return AppLocalizations.t('offer_accepted', lang);
      case 'offer_rejected':
        final shopName = notification.shopName ?? '';
        if (shopName.isNotEmpty) {
          if (lang == 'ar') return 'من قبل $shopName';
          return 'by $shopName';
        }
        return AppLocalizations.t('offer_rejected', lang);
      default:
        return notification.body;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = _getLocalizedTitle(lang);
    final body = _getLocalizedBody(lang);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: notification.read
              ? null
              : Border.all(
                  color: AppTheme.primaryColor.withValues(alpha: 0.20),
                ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1A237E).withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor
                    .withValues(alpha: notification.read ? 0.06 : 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                _iconForType(notification.type),
                color: AppTheme.primaryColor,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: notification.read
                          ? FontWeight.normal
                          : FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  timeAgo(notification.createdAt, lang: lang),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (!notification.read) ...[
                  const SizedBox(height: 5),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppTheme.accentColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
