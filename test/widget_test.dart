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

  test('editorial and interface fonts use Estedad and Vazirmatn', () {
    expect(AppTypography.newsHeadline.fontFamily, 'Estedad');
    expect(AppTypography.newsBody.fontFamily, 'Vazirmatn');
    expect(AppTypography.secondary.fontFamily, 'Vazirmatn');
    expect(AppTypography.ui.fontFamily, 'Vazirmatn');
    expect(AppTheme.light.appBarTheme.titleTextStyle?.fontFamily, 'Vazirmatn');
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

  testWidgets('news preview stays compact when the full news modal opens', (tester) async {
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
    expect(texts.first.maxLines, 2);
    expect(texts.first.style.fontFamily, 'Estedad');
    expect(texts.first.style.fontSize, inInclusiveRange(18, 20));
    expect(texts.last.maxLines, 3);
    expect(texts.last.textAlign, TextAlign.justify);
    expect(texts.first.textAlign, TextAlign.start);
    expect(find.text('۱۴۰۵/۰۸/۱۷'), findsOneWidget);
    expect(find.text('جدید'), findsOneWidget);
    await tester.tap(find.text('ادامه خبر'));
    await tester.pumpAndSettle();
    expect(find.text('متن کامل خبر'), findsOneWidget);
    expect(find.byType(DraggableScrollableSheet), findsOneWidget);
    expect(tester.widgetList<NewsLinkText>(find.byType(NewsLinkText)).any(
      (text) => text.maxLines == null && text.textAlign == TextAlign.justify), isTrue);
    expect(tester.widgetList<NewsLinkText>(find.byType(NewsLinkText)).any(
      (text) => text.maxLines == null), isTrue);
    await tester.tap(find.byTooltip('بستن متن کامل'));
    await tester.pumpAndSettle();
    expect(find.byType(DraggableScrollableSheet), findsNothing);
    expect(tester.widgetList<NewsLinkText>(find.byType(NewsLinkText)).last.maxLines, 3);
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
