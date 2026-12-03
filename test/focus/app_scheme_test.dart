import 'dart:typed_data';

import 'package:PiliPlus/pages/setting/models/model.dart';
import 'package:PiliPlus/pages/setting/models/recommend_settings.dart';
import 'package:PiliPlus/utils/app_scheme.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('recommendation settings omit the old follow exemption', () async {
    GStorage.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    addTearDown(Hive.close);
    expect(
      recommendSettings.whereType<SwitchModel>().map((model) => model.setKey),
      isNot(contains(SettingBoxKey.exemptFilterForFollowed)),
    );
  });

  testWidgets('HTTPS focus links are blocked and numbered live rooms open', (
    tester,
  ) async {
    await tester.pumpWidget(
      GetMaterialApp(
        home: const SizedBox.shrink(),
        builder: FlutterSmartDialog.init(),
        getPages: [
          GetPage(name: '/webview', page: () => const Text('WebView')),
          GetPage(name: '/liveRoom', page: () => Text('Room ${Get.arguments}')),
        ],
      ),
    );
    await tester.pump();

    final toast = find.text('专注版已禁用此入口');
    final webview = find.text('WebView');
    for (final url in const [
      'https://www.bilibili.com/v/popular/weekly',
      'https://bilibili.com/ranking',
      'https://live.bilibili.com/',
      'https://live.bilibili.com/area/123',
      'https://live.bilibili.com/123abc',
    ]) {
      expect(await PiliScheme.routePushFromUrl(url, selfHandle: true), isFalse);
      await tester.pump();
      expect(toast, findsNothing);

      expect(await PiliScheme.routePushFromUrl(url), isFalse);
      await tester.pumpAndSettle();
      expect(toast, findsOneWidget);
      expect(webview, findsNothing);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
    }

    expect(
      await PiliScheme.routePushFromUrl('https://live.bilibili.com/123?from=1'),
      isTrue,
    );
    await tester.pumpAndSettle();
    expect(find.text('Room 123'), findsOneWidget);
  });
}
