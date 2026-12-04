import 'package:flutter_test/flutter_test.dart';
import 'package:telegram_news_reader/features/feed/domain/entities/post.dart';
import 'package:telegram_news_reader/features/feed/domain/utils/news_content.dart';

void main() {
  test('keeps headline and paragraphs while compressing excess blank lines', () {
    final post = Post(id: '1', channelUsername: 'test', channelTitle: 'خبر',
      title: '', content: 'تیتر خبر\n\n\nپاراگراف اول\n\n\n\nپاراگراف دوم',
      sourceUrl: 'https://example.com');
    final result = NewsContent.fromPost(post);
    expect(result.title, 'تیتر خبر');
    expect(result.body, 'پاراگراف اول\n\nپاراگراف دوم');
    expect(NewsContent.original(post), post.content);
  });
}
