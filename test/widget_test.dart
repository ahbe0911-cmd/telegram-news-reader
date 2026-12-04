import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:telegram_news_reader/core/theme/app_theme.dart';
import 'package:telegram_news_reader/features/media/presentation/pages/image_viewer_page.dart';
import 'package:telegram_news_reader/core/theme/channel_accent.dart';
import 'package:telegram_news_reader/features/media/presentation/pages/office_document_viewer_page.dart';
import 'package:telegram_news_reader/features/feed/domain/entities/post.dart';
import 'package:telegram_news_reader/features/feed/presentation/widgets/post_card.dart';
import 'package:telegram_news_reader/features/feed/presentation/widgets/news_link_text.dart';

void main() {
  test('light theme uses Material 3 with the app surface palette', () {
    final theme = AppTheme.light;

    expect(theme.useMaterial3, isTrue);
    expect(theme.scaffoldBackgroundColor, isNot(Colors.white));
    expect(theme.colorScheme.primary, isNot(Colors.transparent));
  });

  test('dark and AMOLED use distinct accessible surfaces', () {
    final dark = AppTheme.dark();
    final amoled = AppTheme.dark(amoled: true);
    expect(dark.brightness, Brightness.dark);
    expect(dark.scaffoldBackgroundColor, const Color(0xFF0B0F19));
    expect(amoled.scaffoldBackgroundColor, Colors.black);
    expect(dark.colorScheme.primary, const Color(0xFF38BDF8));
  });

  test('editorial and interface fonts map to four distinct families', () {
    expect(AppTypography.newsHeadline.fontFamily, 'Titr');
    expect(AppTypography.newsBody.fontFamily, 'Rooznameh');
    expect(AppTypography.secondary.fontFamily, 'Nazanin');
    expect(AppTypography.ui.fontFamily, 'Vazir');
    expect(AppTheme.light.appBarTheme.titleTextStyle?.fontFamily, 'Vazir');
  });

  test('channel accent is stable and varies across channel IDs', () {
    final a = ChannelAccent.forSource('technology_news');
    expect(ChannelAccent.forSource('technology_news'), a);
    expect(ChannelAccent.forSource('financial_market'), isNot(a));
  });

  test('lightbox is a stateful fullscreen photo viewer', () {
    const viewer = ImageViewerPage(url: 'https://example.com/image.jpg');
    expect(viewer, isA<StatefulWidget>());
  });

  test('Office viewer is an in-app read-only page', () {
    const viewer = OfficeDocumentViewerPage(
      path: '/fake/document.docx',
      fileName: 'document.docx',
    );
    expect(viewer, isA<StatefulWidget>());
  });

  testWidgets('news preview is compact and expands when tapped', (tester) async {
    final post = Post(
      id: 'test:1',
      channelUsername: 'news',
      channelTitle: 'اخبار',
      title: 'یک تیتر آزمایشی',
      content: List.filled(40, 'متن خبر').join(' '),
      sourceUrl: 'https://example.com',
      publishedAt: DateTime(2026, 11, 8, 12),
    );
    var opened = 0;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: SingleChildScrollView(
        child: PostCard(post: post, isBookmarked: false, onRead: () => opened++),
      )),
    ));
    final texts = tester.widgetList<NewsLinkText>(find.byType(NewsLinkText)).toList();
    expect(texts.length, 2);
    expect(texts.first.maxLines, 3);
    expect(texts.first.style.fontFamily, 'Titr');
    expect(texts.first.style.fontSize, inInclusiveRange(18, 20));
    expect(texts.last.maxLines, 2);
    expect(find.text('۱۴۰۵/۰۸/۱۷'), findsOneWidget);
    expect(find.text('جدید'), findsOneWidget);
    await tester.tap(find.text('ادامه خبر'));
    await tester.pump();
    final expanded = tester.widgetList<NewsLinkText>(find.byType(NewsLinkText)).toList();
    expect(expanded.last.maxLines, isNull);
    expect(opened, 1);
  });
  test('per-post accents are stable and vary by message ID', () {
    final first = ChannelAccent.forPost('channel:1');
    expect(ChannelAccent.forPost('channel:1'), first);
    expect(ChannelAccent.forPost('channel:2'), isNot(first));
    expect(ChannelAccent.forPost('channel:1', brightness: Brightness.dark),
      isNot(first));
  });

  testWidgets('read news loses its tint and shows read state', (tester) async {
    final post = Post(id: 'test:read', channelUsername: 'news',
      channelTitle: 'اخبار', title: 'تیتر', content: 'متن',
      sourceUrl: 'https://example.com');
    Widget frame(bool read) => MaterialApp(theme: AppTheme.light,
      home: Scaffold(body: PostCard(post: post, isBookmarked: false, isRead: read)));
    await tester.pumpWidget(frame(false));
    expect(find.text('جدید'), findsOneWidget);
    final unreadColor = tester.widget<Card>(find.byType(Card)).color;
    await tester.pumpWidget(frame(true));
    await tester.pumpAndSettle();
    expect(find.text('جدید'), findsNothing);
    expect(find.text('خوانده شده'), findsOneWidget);
    expect(tester.widget<Card>(find.byType(Card)).color, isNot(unreadColor));
    expect(tester.takeException(), isNull);
  });

}
