import 'package:flutter_test/flutter_test.dart';
import 'package:telegram_news_reader/features/feed/domain/entities/post.dart';
import 'package:telegram_news_reader/features/media/data/universal_file_handler.dart';

void main() {
  test('document attachments route by actual filename extension', () {
    PostAttachment file(String name) => PostAttachment(url: 'tdlib://file/7',
      type: PostAttachmentType.document, fileName: name);
    expect(UniversalFileHandler.effectiveType(file('clip.MKV')), PostAttachmentType.video);
    expect(UniversalFileHandler.effectiveType(file('voice.opus')), PostAttachmentType.audio);
    expect(UniversalFileHandler.effectiveType(file('photo.heic')), PostAttachmentType.image);
    expect(UniversalFileHandler.classify(file('slides.PPTX')), FileKind.presentation);
    expect(UniversalFileHandler.classify(file('archive.rar')), FileKind.archive);
    expect(UniversalFileHandler.classify(file('app.apk')), FileKind.binary);
    expect(UniversalFileHandler.sizeLabel(null), 'اندازه نامشخص');
  });
}
