import '../../../channels/domain/entities/telegram_channel.dart';
import '../../domain/entities/post.dart';

typedef ChannelFetcher = Future<List<Post>> Function(TelegramChannel);

/// RSS is opt-in and never receives a private channel key, Telegram API
/// credentials, or account session. Native requests are not raced or duplicated.
final class HybridFeedDataSource {
  const HybridFeedDataSource({
    required this.fetchNative, required this.fetchRss,
    required this.allowRss, required this.waitForConnection,
    required this.isConnected,
  });

  final ChannelFetcher fetchNative;
  final ChannelFetcher fetchRss;
  final bool Function() allowRss;
  final Future<bool> Function() waitForConnection;
  final bool Function() isConnected;

  Future<List<Post>> fetchChannel(TelegramChannel channel) async {
    if (!allowRss() || channel.isPrivateChat ||
        !RegExp(r'^[A-Za-z0-9_]{5,32}$').hasMatch(channel.username)) {
      return fetchNative(channel);
    }
    if (isConnected() || await waitForConnection() || !allowRss()) {
      return fetchNative(channel);
    }
    try {
      return await fetchRss(channel);
    } catch (_) {
      if (isConnected()) return fetchNative(channel);
      rethrow;
    }
  }
}
