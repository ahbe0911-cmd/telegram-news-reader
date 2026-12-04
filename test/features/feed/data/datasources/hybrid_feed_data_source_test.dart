import 'package:flutter_test/flutter_test.dart';
import 'package:telegram_news_reader/features/channels/domain/entities/telegram_channel.dart';
import 'package:telegram_news_reader/features/feed/data/datasources/hybrid_feed_data_source.dart';

void main() {
  test('private channels and opt-out never invoke third-party RSS', () async {
    var native = 0;
    var rss = 0;
    var allowed = true;
    final source = HybridFeedDataSource(
      fetchNative: (_) async { native++; return const []; },
      fetchRss: (_) async { rss++; return const []; },
      allowRss: () => allowed,
      waitForConnection: () async => false,
      isConnected: () => false,
    );
    await source.fetchChannel(TelegramChannel(username: '', chatId: -10012345));
    allowed = false;
    await source.fetchChannel(TelegramChannel(username: 'public_news'));
    expect(native, 2);
    expect(rss, 0);
  });

  test('public channel can use opted-in fallback after reconnect window', () async {
    var native = 0;
    var rss = 0;
    var connected = false;
    final source = HybridFeedDataSource(
      fetchNative: (_) async { native++; return const []; },
      fetchRss: (_) async { rss++; return const []; },
      allowRss: () => true,
      waitForConnection: () async => connected,
      isConnected: () => connected,
    );
    final channel = TelegramChannel(username: 'public_news');
    await source.fetchChannel(channel);
    connected = true;
    await source.fetchChannel(channel);
    expect(rss, 1);
    expect(native, 1);
  });
}
