import 'dart:async';

import 'package:dio/dio.dart';
import 'package:isar_community/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../features/bookmarks/data/models/bookmark_record.dart';
import '../../features/bookmarks/data/repositories/bookmark_repository_impl.dart';
import '../../features/bookmarks/domain/entities/bookmark.dart';
import '../../features/bookmarks/domain/repositories/bookmark_repository.dart';
import '../../features/channels/data/models/telegram_channel_record.dart';
import '../../features/channels/data/repositories/channel_repository_impl.dart';
import '../../features/channels/domain/entities/telegram_channel.dart';
import '../../features/channels/domain/repositories/channel_repository.dart';
import '../../features/feed/data/datasources/telegram_tdlib_remote_data_source.dart';
import '../../features/feed/data/datasources/telegram_rss_remote_data_source.dart';
import '../../features/feed/data/datasources/hybrid_feed_data_source.dart';
import '../../features/feed/data/parsers/telegram_rss_parser.dart';
import '../settings/app_settings.dart';
import '../../features/telegram/telegram_providers.dart';
import '../../features/telegram/data/connection_health_monitor.dart';
import '../../features/feed/data/repositories/feed_repository_impl.dart';
import '../../features/feed/domain/entities/feed_page.dart';
import '../../features/feed/domain/entities/post.dart';
import '../../features/feed/domain/repositories/feed_repository.dart';
import '../../features/feed/domain/utils/post_ordering.dart';
import '../config/app_config.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
Dio dioClient(Ref ref) {
  final client = Dio(
    BaseOptions(
      connectTimeout: AppConfig.connectTimeout,
      receiveTimeout: AppConfig.receiveTimeout,
      sendTimeout: AppConfig.sendTimeout,
      followRedirects: true,
      maxRedirects: 5,
      headers: const {
        'Accept': 'application/rss+xml, application/xml, text/xml;q=0.9, */*;q=0.8',
      },
    ),
  );

  ref.onDispose(() => client.close(force: true));
  return client;
}

@Riverpod(keepAlive: true)
TelegramTdlibRemoteDataSource telegramTdlibRemoteDataSource(Ref ref) {
  return TelegramTdlibRemoteDataSource(
    telegram: ref.watch(telegramTdlibServiceProvider),
  );
}

@Riverpod(keepAlive: true)
FeedRepository feedRepository(Ref ref) {
  final telegram = ref.watch(telegramTdlibServiceProvider);
  final native = ref.watch(telegramTdlibRemoteDataSourceProvider);
  final rss = TelegramRssRemoteDataSource(dio: ref.watch(dioClientProvider),
      parser: TelegramRssParser(), baseUrl: AppConfig.rssHubBaseUrl);
  final source = HybridFeedDataSource(
    fetchNative: native.fetchChannel,
    fetchRss: rss.fetchChannel,
    allowRss: () => AppSettings.instance.rssFallbackEnabled && telegram.isAuthorized,
    waitForConnection: telegram.connectionHealth.waitForConnection,
    isConnected: () => telegram.connectionHealth.value == TelegramConnectionState.connected,
  );
  return FeedRepositoryImpl(fetchChannel: source.fetchChannel);
}

@Riverpod(keepAlive: true)
Future<Isar> isarDatabase(Ref ref) async {
  final directory = await getApplicationDocumentsDirectory();
  final database = await Isar.open(
    [
      BookmarkRecordSchema,
      TelegramChannelRecordSchema,
    ],
    directory: directory.path,
    name: AppConfig.databaseName,
  );

  ref.onDispose(() => unawaited(database.close()));
  return database;
}

@Riverpod(keepAlive: true)
Future<BookmarkRepository> bookmarkRepository(Ref ref) async {
  final database = await ref.watch(isarDatabaseProvider.future);
  return BookmarkRepositoryImpl(database);
}

@Riverpod(keepAlive: true)
Future<ChannelRepository> channelRepository(Ref ref) async {
  final database = await ref.watch(isarDatabaseProvider.future);
  return ChannelRepositoryImpl(database);
}

@Riverpod(keepAlive: true)
Stream<List<Bookmark>> savedBookmarks(Ref ref) async* {
  final repository = await ref.watch(bookmarkRepositoryProvider.future);
  yield* repository.watchAll();
}

@Riverpod(keepAlive: true)
Stream<List<TelegramChannel>> telegramChannels(Ref ref) async* {
  final repository = await ref.watch(channelRepositoryProvider.future);
  yield* repository.watchAll();
}

/// A short-lived preview from the authenticated TDLib database, independent
/// of the network request. Never create an unencrypted second database.
@riverpod
Future<FeedPage> cachedFeedPage(Ref ref) async {
  final source = ref.watch(telegramTdlibRemoteDataSourceProvider);
  final channels = (await ref.watch(telegramChannelsProvider.future))
      .where((channel) => channel.enabled && channel.chatId != null)
      .toList(growable: false);
  final posts = <String, Post>{};
  var cursor = 0;
  Future<void> worker() async {
    while (cursor < channels.length) {
      final channel = channels[cursor++];
      try {
        final cached = await source.fetchCachedChannel(channel);
        for (final post in cached) {
          posts[post.id] = post;
        }
      } catch (_) {
        // Missing local history is normal; the live feed is independent.
      }
    }
  }
  await Future.wait(List.generate(channels.length.clamp(0, 4).toInt(),
      (_) => worker()));
  final ordered = posts.values.toList()..sort(comparePostsNewestFirst);
  final preview = ordered.take(AppConfig.feedPageSize).toList();
  return FeedPage(posts: preview, offset: 0, nextOffset: preview.length,
      hasMore: false, fetchedAt: null, isStale: true);
}

@Riverpod(keepAlive: true)
Future<FeedPage> feedPage(
  Ref ref, {
  int offset = 0,
  bool forceRefresh = false,
}) async {
  final channelRepository = await ref.watch(channelRepositoryProvider.future);
  final channels = await channelRepository.getEnabled();
  final repository = ref.watch(feedRepositoryProvider);

  return repository.getPage(
    channels: channels,
    offset: offset,
    pageSize: AppConfig.feedPageSize,
    forceRefresh: forceRefresh,
  );
}

@Riverpod(keepAlive: true)
Future<List<Post>> feedPosts(Ref ref) async {
  final channelRepository = await ref.watch(channelRepositoryProvider.future);
  final channels = await channelRepository.getEnabled();
  final repository = ref.watch(feedRepositoryProvider);

  final posts = <Post>[];
  var offset = 0;
  var hasMore = true;

  while (hasMore && posts.length < 100) {
    final page = await repository.getPage(
      channels: channels,
      offset: offset,
      pageSize: AppConfig.feedPageSize,
    );

    posts.addAll(page.posts);
    offset = page.nextOffset;
    hasMore = page.hasMore;
    if (page.posts.isEmpty) break;
  }

  return List.unmodifiable(posts);
}
