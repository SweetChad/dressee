import 'package:dressee/services/share/fallback_share_service.dart';
import 'package:dressee/services/share/share_payload.dart';
import 'package:dressee/services/share/share_result.dart';
import 'package:dressee/services/share/share_service.dart';
import 'package:dressee/services/share/share_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('composeShareText', () {
    const base = SharePayload(title: 'Образ', text: 'Текст образа');

    test('returns the payload text when there is no url', () {
      expect(composeShareText(base), 'Текст образа');
    });

    test('ignores a blank url', () {
      const payload = SharePayload(
        title: 'Образ',
        text: 'Текст образа',
        url: '   ',
      );
      expect(composeShareText(payload), 'Текст образа');
    });

    test('appends the url when it is missing from the text', () {
      const payload = SharePayload(
        title: 'Образ',
        text: 'Текст образа',
        url: 'https://dressee.app/o/1',
      );
      expect(
        composeShareText(payload),
        'Текст образа\nhttps://dressee.app/o/1',
      );
    });

    test('does not duplicate a url already contained in the text', () {
      const payload = SharePayload(
        title: 'Образ',
        text: 'Текст образа https://dressee.app/o/1',
        url: 'https://dressee.app/o/1',
      );
      expect(composeShareText(payload), 'Текст образа https://dressee.app/o/1');
    });
  });

  group('PlatformShareService', () {
    test('uses native sharing when it succeeds', () async {
      final shared = <SharePayload>[];
      final copies = <String>[];
      final service = PlatformShareService(
        shareNative: (payload) async {
          shared.add(payload);
          return true;
        },
        writeClipboard: (text) async => copies.add(text),
      );
      const payload = SharePayload(
        title: 'Образ',
        text: 'Текст образа',
        url: 'https://dressee.app/o/1',
      );

      final result = await service.share(payload);

      expect(result.status, ShareStatus.shared);
      expect(result.isSuccess, isTrue);
      expect(shared, [payload]);
      expect(copies, isEmpty);
    });

    test('falls back to copying text when native sharing is unavailable',
        () async {
      final copies = <String>[];
      final service = PlatformShareService(
        shareNative: (_) async => false,
        writeClipboard: (text) async => copies.add(text),
      );
      const payload = SharePayload(title: 'Образ', text: 'Текст образа');

      final result = await service.share(payload);

      expect(result.status, ShareStatus.copied);
      expect(result.isSuccess, isTrue);
      expect(result.message, 'Текст скопирован');
      expect(copies, ['Текст образа']);
    });

    test('falls back to copying the link when native sharing throws',
        () async {
      final copies = <String>[];
      final service = PlatformShareService(
        shareNative: (_) async => throw StateError('no share sheet'),
        writeClipboard: (text) async => copies.add(text),
      );
      const payload = SharePayload(
        title: 'Образ',
        text: 'Текст образа',
        url: 'https://dressee.app/o/1',
      );

      final result = await service.share(payload);

      expect(result.status, ShareStatus.copied);
      expect(result.message, 'Ссылка скопирована');
      expect(copies, ['Текст образа\nhttps://dressee.app/o/1']);
    });

    test('returns failure without throwing when the clipboard also fails',
        () async {
      final service = PlatformShareService(
        shareNative: (_) async => false,
        writeClipboard: (_) async => throw StateError('clipboard denied'),
      );

      final result = await service.share(
        const SharePayload(title: 'Образ', text: 'Текст'),
      );

      expect(result.status, ShareStatus.failed);
      expect(result.isSuccess, isFalse);
      expect(result.message, 'Не удалось поделиться');
    });

    test('rejects a blank title like the stub service', () async {
      final service = PlatformShareService(
        shareNative: (_) async => true,
        writeClipboard: (_) async {},
      );

      await expectLater(
        service.share(const SharePayload(title: '   ', text: 'Текст')),
        throwsArgumentError,
      );
    });

    test('rejects a blank text like the stub service', () async {
      final service = PlatformShareService(
        shareNative: (_) async => true,
        writeClipboard: (_) async {},
      );

      await expectLater(
        service.share(const SharePayload(title: 'Образ', text: '')),
        throwsArgumentError,
      );
    });

    test('is usable through the ShareService interface', () async {
      final ShareService service = PlatformShareService(
        shareNative: (_) async => false,
        writeClipboard: (_) async {},
      );

      final result = await service.share(
        const SharePayload(title: 'Образ', text: 'Текст'),
      );

      expect(result.status, ShareStatus.copied);
    });
  });
}
