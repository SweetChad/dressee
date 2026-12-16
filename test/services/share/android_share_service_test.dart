import 'package:dressee/services/share/android_share_service.dart';
import 'package:dressee/services/share/share_payload.dart';
import 'package:dressee/services/share/share_result.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('dressee/share');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<MethodCall> calls;

  setUp(() {
    calls = <MethodCall>[];
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
  });

  void mockShare(Future<Object?> Function(MethodCall call) handler) {
    messenger.setMockMethodCallHandler(channel, (call) {
      calls.add(call);
      return handler(call);
    });
  }

  test('invokes the platform channel with title, text and url', () async {
    mockShare((_) async => true);
    final service = AndroidShareService(
      channel: channel,
      writeClipboard: (_) async {},
    );

    final result = await service.share(
      const SharePayload(
        title: 'Образ',
        text: 'Текст образа',
        url: 'https://dressee.app/o/1',
      ),
    );

    expect(result.status, ShareStatus.shared);
    expect(result.isSuccess, isTrue);
    expect(calls, hasLength(1));
    expect(calls.single.method, 'share');
    expect(calls.single.arguments, <String, Object?>{
      'title': 'Образ',
      'text': 'Текст образа\nhttps://dressee.app/o/1',
      'url': 'https://dressee.app/o/1',
    });
  });

  test('falls back to the clipboard when the platform answers false',
      () async {
    mockShare((_) async => false);
    final copies = <String>[];
    final service = AndroidShareService(
      channel: channel,
      writeClipboard: (text) async => copies.add(text),
    );

    final result = await service.share(
      const SharePayload(title: 'Образ', text: 'Текст образа'),
    );

    expect(result.status, ShareStatus.copied);
    expect(result.message, 'Текст скопирован');
    expect(copies, ['Текст образа']);
  });

  test('falls back to the clipboard when the platform throws', () async {
    mockShare((_) async => throw PlatformException(code: 'unavailable'));
    final copies = <String>[];
    final service = AndroidShareService(
      channel: channel,
      writeClipboard: (text) async => copies.add(text),
    );

    final result = await service.share(
      const SharePayload(title: 'Образ', text: 'Текст образа'),
    );

    expect(result.status, ShareStatus.copied);
    expect(copies, ['Текст образа']);
  });

  test('falls back to the clipboard when no platform handler exists',
      () async {
    final copies = <String>[];
    final service = AndroidShareService(
      channel: channel,
      writeClipboard: (text) async => copies.add(text),
    );

    final result = await service.share(
      const SharePayload(title: 'Образ', text: 'Текст образа'),
    );

    expect(result.status, ShareStatus.copied);
    expect(copies, ['Текст образа']);
  });

  test('returns failure without throwing when clipboard also fails', () async {
    mockShare((_) async => false);
    final service = AndroidShareService(
      channel: channel,
      writeClipboard: (_) async => throw StateError('denied'),
    );

    final result = await service.share(
      const SharePayload(title: 'Образ', text: 'Текст образа'),
    );

    expect(result.status, ShareStatus.failed);
    expect(result.isSuccess, isFalse);
  });
}
