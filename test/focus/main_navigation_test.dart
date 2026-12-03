import 'dart:typed_data';

import 'package:PiliPlus/models/common/bar_hide_type.dart';
import 'package:PiliPlus/models/common/nav_bar_config.dart';
import 'package:PiliPlus/models/user/info.dart';
import 'package:PiliPlus/pages/main/controller.dart';
import 'package:PiliPlus/services/account_service.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final empty = Uint8List(0);
    addTearDown(Hive.close);
    addTearDown(Get.reset);
    GStorage.setting = await Hive.openBox('setting', bytes: empty);
    GStorage.userInfo = await Hive.openBox<UserInfoData>(
      'userInfo',
      bytes: empty,
    );
    await GStorage.setting.putAll({
      SettingBoxKey.mainTabBarView: true,
      SettingBoxKey.hideBottomBar: true,
    });
    Get.put(AccountService());
  });

  for (final mode in BarHideType.values) {
    test(
      'returning to search restores the bottom bar in ${mode.name} mode',
      () async {
        await GStorage.setting.put(SettingBoxKey.barHideType, mode.index);
        final controller = MainController();
        addTearDown(controller.onClose);
        controller.selectedIndex.value = NavigationBarType.mine.index;
        controller.onInit();

        controller.barOffset?.value = 24.0;
        controller.showBottomBar?.value = false;
        controller.setIndex(NavigationBarType.search.index);

        switch (mode) {
          case .sync:
            expect(controller.barOffset?.value, 0.0);
          case .instant:
            expect(controller.showBottomBar?.value, isTrue);
        }
      },
    );
  }
}
