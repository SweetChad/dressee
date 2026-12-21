import 'package:dressee/data/data.dart';
import 'package:dressee/data/library/library.dart';
import 'package:dressee/data/local/local_storage.dart';
import 'package:dressee/main.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecoverableFakeStorage implements RecoverableLocalStorage {
  final Map<String, String> _values = <String, String>{};
  void Function()? _listener;

  bool get hasListener => _listener != null;

  void triggerRecovery() {
    _listener?.call();
  }

  @override
  void setRecoveryListener(void Function()? listener) {
    _listener = listener;
  }

  @override
  bool takeRecoveredFromBackup() => false;

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }
}

void main() {
  testWidgets('shows a single recovery notice when backup data is restored', (
    tester,
  ) async {
    final storage = _RecoverableFakeStorage();
    await tester.pumpWidget(
      DresseeApp(
        wardrobe: InMemoryWardrobeRepository(),
        outfits: InMemoryOutfitRepository(),
        library: InMemoryLibraryRepository(),
        storage: storage,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Данные восстановлены из копии'), findsNothing);
    expect(storage.hasListener, isTrue);

    storage.triggerRecovery();
    storage.triggerRecovery();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Данные восстановлены из копии'), findsOneWidget);
  });
}
