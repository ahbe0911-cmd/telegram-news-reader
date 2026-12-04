import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../media/presentation/widgets/audio_queue_controller.dart';
import '../../media/presentation/widgets/audio_mini_player.dart';

import '../../bookmarks/presentation/pages/bookmarks_page.dart';
import '../../channels/presentation/pages/channels_page.dart';
import '../../feed/presentation/pages/feed_page.dart';
import '../../settings/presentation/pages/settings_page.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _selectedIndex = 0;

  void _openChannels() {
    setState(() => _selectedIndex = 1);
  }

  @override
  Widget build(BuildContext context) {
    final audio = ref.watch(audioQueueProvider);
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          FeedPage(
            onOpenChannels: _openChannels,
            isActive: _selectedIndex == 0,
          ),
          const ChannelsPage(),
          const BookmarksPage(),
          const SettingsPage(),
        ],
      ),
      bottomNavigationBar: SafeArea(top: false, child: Column(mainAxisSize: MainAxisSize.min, children: [
        AudioMiniPlayer(controller: audio),
        Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 8),
        child: ClipRRect(borderRadius: BorderRadius.circular(26),
          child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: NavigationBar(
        backgroundColor: Theme.of(context).colorScheme.surface.withValues(alpha: 0.94),
        elevation: 0,
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dynamic_feed_outlined),
            selectedIcon: Icon(Icons.dynamic_feed_rounded),
            label: 'خبرها',
          ),
          NavigationDestination(
            icon: Icon(Icons.campaign_outlined),
            selectedIcon: Icon(Icons.campaign_rounded),
            label: 'کانال‌ها',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border_rounded),
            selectedIcon: Icon(Icons.bookmark_rounded),
            label: 'ذخیره‌شده‌ها',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'تنظیمات',
          ),
        ],
      ))))
      ])),
    );
  }
}
