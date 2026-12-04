import 'package:flutter_test/flutter_test.dart';
import 'package:telegram_news_reader/features/feed/domain/entities/post.dart';
import 'package:telegram_news_reader/features/feed/domain/utils/feed_filter.dart';

void main() {
  Post post(String id, String channel, String content) => Post(id: id, channelUsername: channel, channelTitle: channel, title: '', content: content, sourceUrl: '');
  test('Persian variants and keywords are normalized', () {
    expect(filterFeedPosts([post('1', 'a', 'تخفيف ويژه'), post('2', 'a', 'خبر ورزشی')], mutedKeywords: ['تخفیف']).map((p) => p.id), ['2']);
  });
  test('only duplicate long text from other channels is collapsed', () {
    final message = List.filled(15, 'خبر امروز').join(' ');
    final posts = [post('1', 'a', message), post('2', 'b', message), post('3', 'a', message), post('4', 'b', '')];
    expect(filterFeedPosts(posts, collapseDuplicates: true).map((p) => p.id), ['1','3','4']);
    expect(filterFeedPosts(posts, channelNames: {'b'}).map((p) => p.id), ['2','4']);
  });
}
