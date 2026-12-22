import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:kakeibo_flutter/app/app.dart';
import 'package:kakeibo_flutter/core/storage/token_storage.dart';
import 'package:kakeibo_flutter/features/auth/presentation/providers/auth_provider.dart';

class FakeTokenStorage extends TokenStorage {
  @override
  Future<String?> readToken() async => null;

  @override
  Future<void> saveToken(String token) async {}

  @override
  Future<void> deleteToken() async {}
}

void main() {
  testWidgets('未ログイン時にログイン画面が表示される', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [tokenStorageProvider.overrideWithValue(FakeTokenStorage())],
        child: const KakeiboApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('家計簿にログイン'), findsOneWidget);
    expect(find.text('ログイン'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
  });
}
