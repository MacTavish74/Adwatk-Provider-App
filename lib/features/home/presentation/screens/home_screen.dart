import 'package:car_shop/core/localization/app_localizations.dart';
import 'package:car_shop/core/localization/locale_provider.dart';
import 'package:car_shop/features/chat/presentation/pages/chats_page.dart';
import 'package:car_shop/features/notifications/presentation/providers/notification_providers.dart';
import 'package:car_shop/features/requests/presentation/pages/accepted_page.dart';
import 'package:car_shop/features/requests/presentation/pages/home_page.dart';
import 'package:car_shop/features/requests/presentation/pages/pending_page.dart';
import 'package:car_shop/features/settings/presentation/pages/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _currentIndex = 0;

  static const _pages = [
    HomePage(),
    PendingPage(),
    AcceptedPage(),
    ChatsPage(),
    SettingsPage(),
  ];

  @override
  void initState() {
    super.initState();
    // Allow dashboard cards to switch tabs
    HomePage.onSwitchTab = (index) {
      if (mounted) setState(() => _currentIndex = index);
    };
  }

  @override
  void dispose() {
    HomePage.onSwitchTab = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = ref.watch(unreadNotificationCountProvider);
    final lang = ref.watch(localeProvider).languageCode;
    final titles = [
      AppLocalizations.t('home', lang),
      AppLocalizations.t('my_offers', lang),
      AppLocalizations.t('accepted', lang),
      AppLocalizations.t('chats', lang),
      AppLocalizations.t('settings', lang),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_currentIndex]),
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined),
                onPressed: () => context.push('/notifications'),
              ),
              if ((unreadCount.valueOrNull ?? 0) > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 18,
                      minHeight: 18,
                    ),
                    child: Text(
                      '${unreadCount.valueOrNull}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: _pages[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) =>
            setState(() => _currentIndex = index),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: AppLocalizations.t('home', lang),
          ),
          NavigationDestination(
            icon: const Icon(Icons.local_offer_outlined),
            selectedIcon: const Icon(Icons.local_offer),
            label: AppLocalizations.t('my_offers', lang),
          ),
          NavigationDestination(
            icon: const Icon(Icons.check_circle_outline),
            selectedIcon: const Icon(Icons.check_circle),
            label: AppLocalizations.t('accepted', lang),
          ),
          NavigationDestination(
            icon: const Icon(Icons.chat_outlined),
            selectedIcon: const Icon(Icons.chat),
            label: AppLocalizations.t('chats', lang),
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings),
            label: AppLocalizations.t('settings', lang),
          ),
        ],
      ),
    );
  }
}
