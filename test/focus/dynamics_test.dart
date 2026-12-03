import 'dart:io';

import 'package:PiliPlus/http/api.dart';
import 'package:PiliPlus/http/init.dart';
import 'package:PiliPlus/http/video.dart';
import 'package:PiliPlus/models/common/account_type.dart';
import 'package:PiliPlus/models/common/dynamic/dynamics_type.dart';
import 'package:PiliPlus/pages/dynamics/controller.dart';
import 'package:PiliPlus/pages/dynamics_tab/controller.dart';
import 'package:PiliPlus/services/account_service.dart';
import 'package:PiliPlus/utils/accounts.dart';
import 'package:PiliPlus/utils/accounts/account.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late Map<String, Object?> Function(RequestOptions) responseFor;
  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('focus-dynamics-');
    Hive.init(tempDir.path);
    GStorage.setting = await Hive.openBox('setting');
    GStorage.userInfo = await Hive.openBox('userInfo');
    Get.put(AccountService());
    Request();
    Request.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) => handler.resolve(
          Response(
            requestOptions: options,
            data: {
              'code': 0,
              'data': options.path == '/x/frontend/finger/spi'
                  ? {'b_3': 'test-buvid3', 'b_4': 'test-buvid4'}
                  : responseFor(options),
            },
          ),
        ),
      ),
    );
    Accounts.accountMode[AccountType.main.index] = LoginAccount(
      BiliCookieJar.fromJson({'DedeUserID': '123', 'bili_jct': 'csrf'}),
      null,
      null,
    );
  });

  tearDownAll(() async {
    Request.dio.close();
    Get.reset();
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  test('unfollowing the selected UP returns to all and reloads it', () async {
    responseFor = (options) => switch (options.path) {
      Api.relationMod || Api.followUp => {},
      Api.followDynamic => {'has_more': false},
      _ => throw StateError('Unexpected request: ${options.path}'),
    };
    final dynamics = DynamicsController(routeTag: 'focus-unfollow');
    addTearDown(dynamics.onClose);
    dynamics.onInit();
    final tag = dynamics.tabTag(DynamicsTabType.all);
    final all = Get.put(
      DynamicsTabController(dynamicsType: .all, dynamicsController: dynamics),
      tag: tag,
    );
    addTearDown(() => Get.delete<DynamicsTabController>(tag: tag));
    await all.loadingState.stream.firstWhere((state) => state.isSuccess);

    dynamics.onSelectUp(42);
    await VideoHttp.relationMod(mid: 99, act: 2, reSrc: 11);
    dynamics.refreshAfterFollowChange();
    expect(dynamics.currentMid, 42);

    await VideoHttp.relationMod(mid: 42, act: 2, reSrc: 11);
    await VideoHttp.relationMod(mid: 100, act: 2, reSrc: 11);
    final refreshed = all.loadingState.stream.firstWhere(
      (state) => state.isSuccess,
    );
    dynamics.refreshAfterFollowChange();

    expect((dynamics.currentMid, dynamics.hostMid), (-1, -1));
    expect(dynamics.tabController.index, 0);
    await refreshed;
  });

  test('a fully filtered page stays open until the server ends it', () async {
    final offsets = <String?>[];
    responseFor = (options) {
      expect(options.path, Api.followDynamic);
      offsets.add(options.queryParameters['offset'] as String?);
      final hasMore = offsets.length < 4;
      return {
        'has_more': hasMore,
        'offset': '${offsets.length}',
        'items': [
          {
            'id_str': '42',
            'modules': {
              'module_author': {'mid': 42, if (hasMore) 'following': false},
            },
          },
        ],
      };
    };
    final dynamics = DynamicsController(routeTag: 'focus-pages');
    addTearDown(dynamics.scrollController.dispose);
    final all = DynamicsTabController(
      dynamicsType: .all,
      dynamicsController: dynamics,
    );
    addTearDown(all.onClose);

    await all.queryData();
    expect(offsets, [null, '1', '2']);
    expect(all.loadingState.value.data, isEmpty);
    expect(all.isEnd, isFalse);

    await all.onLoadMore();
    expect(offsets.last, '3');
    expect(all.loadingState.value.data!.single.idStr, '42');
    expect(all.isEnd, isTrue);
  });
}
