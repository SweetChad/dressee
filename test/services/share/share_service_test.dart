import 'package:dressee/domain/models/models.dart';
import 'package:dressee/services/share/outfit_share_payload.dart';
import 'package:dressee/services/share/share_payload.dart';
import 'package:dressee/services/share/share_result.dart';
import 'package:dressee/services/share/share_service.dart';
import 'package:dressee/services/share/stub_share_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Outfit buildOutfit({
    String name = 'Летний лук',
    OutfitContext context = const OutfitContext(
      season: Season.summer,
      weather: Weather.sunny,
      dayPart: DayPart.day,
    ),
  }) {
    return Outfit(
      id: 'outfit-1',
      name: name,
      itemIds: const ['item-1', 'item-2'],
      context: context,
      createdAt: DateTime.utc(2026, 12, 14),
    );
  }

  group('SharePayload', () {
    test('creates an instance with provided values', () {
      const payload = SharePayload(
        title: 'Образ: Летний лук',
        text: 'Текст образа',
        url: 'https://dressee.app/o/1',
      );

      expect(payload.title, 'Образ: Летний лук');
      expect(payload.text, 'Текст образа');
      expect(payload.url, 'https://dressee.app/o/1');
    });

    test('allows a null url', () {
      const payload = SharePayload(title: 't', text: 'x');
      expect(payload.url, isNull);
    });

    test('has value equality and matching hashCode', () {
      const a = SharePayload(title: 't', text: 'x', url: 'u');
      const b = SharePayload(title: 't', text: 'x', url: 'u');
      const c = SharePayload(title: 't', text: 'x');

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
    });

    test('has a readable toString', () {
      const payload = SharePayload(title: 'Заголовок', text: 'x');
      expect(payload.toString(), contains('Заголовок'));
    });
  });

  group('ShareResult', () {
    test('is successful for shared and copied', () {
      const shared = ShareResult(status: ShareStatus.shared);
      const copied = ShareResult(status: ShareStatus.copied);

      expect(shared.isSuccess, isTrue);
      expect(copied.isSuccess, isTrue);
    });

    test('is not successful for failed', () {
      const failed = ShareResult(
        status: ShareStatus.failed,
        message: 'Сервис недоступен',
      );

      expect(failed.isSuccess, isFalse);
      expect(failed.message, 'Сервис недоступен');
    });

    test('has value equality and matching hashCode', () {
      const a = ShareResult(status: ShareStatus.copied, message: 'm');
      const b = ShareResult(status: ShareStatus.copied, message: 'm');
      const c = ShareResult(status: ShareStatus.shared, message: 'm');

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
    });

    test('has a readable toString', () {
      const result = ShareResult(status: ShareStatus.failed);
      expect(result.toString(), contains('failed'));
    });
  });

  group('buildOutfitSharePayload', () {
    test('uses the outfit name in the title', () {
      final payload = buildOutfitSharePayload(buildOutfit(name: 'Утренний лук'));
      expect(payload.title, 'Образ: Утренний лук');
    });

    test('includes the outfit name and Russian context summary', () {
      final payload = buildOutfitSharePayload(
        buildOutfit(
          name: 'Осенний лук',
          context: const OutfitContext(
            season: Season.autumn,
            weather: Weather.rain,
            dayPart: DayPart.evening,
          ),
        ),
      );

      expect(payload.text, contains('Осенний лук'));
      expect(payload.text, contains('Осень'));
      expect(payload.text, contains('Дождь'));
      expect(payload.text, contains('Вечер'));
      expect(payload.text, contains('dressee'));
    });

    test('omits the url when not provided', () {
      final payload = buildOutfitSharePayload(buildOutfit());
      expect(payload.url, isNull);
    });

    test('appends the url when provided', () {
      final payload = buildOutfitSharePayload(
        buildOutfit(),
        url: 'https://dressee.app/o/1',
      );

      expect(payload.url, 'https://dressee.app/o/1');
      expect(payload.text, contains('https://dressee.app/o/1'));
    });
  });

  group('StubShareService', () {
    test('is usable through the ShareService interface', () async {
      final ShareService service = StubShareService();

      final result = await service.share(
        const SharePayload(title: 't', text: 'x'),
      );

      expect(result.status, ShareStatus.shared);
      expect(result.isSuccess, isTrue);
    });

    test('records every call', () async {
      final service = StubShareService();
      const first = SharePayload(title: 'Первый', text: 'a');
      const second = SharePayload(title: 'Второй', text: 'b');

      await service.share(first);
      await service.share(second);

      expect(service.calls, [first, second]);
    });

    test('returns the configured status', () async {
      final service = StubShareService(status: ShareStatus.copied);

      final result = await service.share(
        const SharePayload(title: 't', text: 'x'),
      );

      expect(result.status, ShareStatus.copied);
      expect(result.isSuccess, isTrue);
    });

    test('returns failure without throwing', () async {
      final service = StubShareService(status: ShareStatus.failed);
      const payload = SharePayload(title: 't', text: 'x');

      final result = await service.share(payload);

      expect(result.status, ShareStatus.failed);
      expect(result.isSuccess, isFalse);
      expect(service.calls, [payload]);
    });

    test('uses an override keyed by title', () async {
      const override = ShareResult(
        status: ShareStatus.failed,
        message: 'недоступно',
      );
      final service = StubShareService(
        overrides: {'Особый образ': override},
      );

      final matched = await service.share(
        const SharePayload(title: 'Особый образ', text: 'x'),
      );
      final other = await service.share(
        const SharePayload(title: 'Другой', text: 'y'),
      );

      expect(matched, override);
      expect(other.status, ShareStatus.shared);
    });

    test('applies the configured delay', () async {
      final service = StubShareService(
        delay: const Duration(milliseconds: 20),
      );
      final stopwatch = Stopwatch()..start();

      await service.share(const SharePayload(title: 't', text: 'x'));

      stopwatch.stop();
      expect(stopwatch.elapsed, greaterThanOrEqualTo(
        const Duration(milliseconds: 15),
      ));
    });

    test('rejects a blank title', () async {
      final service = StubShareService();

      await expectLater(
        service.share(const SharePayload(title: '   ', text: 'x')),
        throwsArgumentError,
      );
    });

    test('rejects a blank text', () async {
      final service = StubShareService();

      await expectLater(
        service.share(const SharePayload(title: 't', text: '')),
        throwsArgumentError,
      );
    });
  });
}
