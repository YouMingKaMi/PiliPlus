import 'dart:async';
import 'dart:typed_data';

import 'package:PiliPlus/http/init.dart';
import 'package:PiliPlus/pages/search/controller.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('matches a whole BV or AV ID and preserves BV payload case', () {
    expect(
      SSearchController.parseVideoId('bv17x411w7KC'),
      (av: null, bv: 'bv17x411w7KC'),
    );
    expect(SSearchController.parseVideoId('AV170001'), (av: 170001, bv: null));
    for (final text in ['推荐 av170001', 'BV17x411w7KC extra', '170001', 'av']) {
      expect(SSearchController.parseVideoId(text), (av: null, bv: null));
    }
  });

  test('same-text suggestions expire on clear and disabling', () async {
    final empty = Uint8List(0);
    GStorage.setting = await Hive.openBox('setting', bytes: empty);
    GStorage.historyWord = await Hive.openBox('historyWord', bytes: empty);
    GStorage.localCache = await Hive.openBox('localCache', bytes: empty);
    addTearDown(Hive.close);
    await GStorage.localCache.putAll({
      LocalCacheKey.timeStamp: DateTime.now().millisecondsSinceEpoch,
      LocalCacheKey.mixinKey: 'test',
    });

    const term = 'same query';
    final search = Get.put(SSearchController('focus-test'))
      ..controller.text = term;
    addTearDown(() {
      Get
        ..delete<SSearchController>()
        ..delete<BaseSearchController>();
    });

    Request();
    late Completer<(RequestOptions, RequestInterceptorHandler)> pending;
    final interceptor = InterceptorsWrapper(
      onRequest: (options, handler) => pending.complete((options, handler)),
    );
    Request.dio.interceptors.insert(0, interceptor);
    addTearDown(() => Request.dio.interceptors.remove(interceptor));

    Future<Future<void> Function(String)> startRequest() async {
      pending = Completer();
      final response = search.onValueChanged(term);
      final (options, handler) = await pending.future;
      return (suggestion) {
        handler.resolve(
          Response(
            requestOptions: options,
            data: {
              'code': 0,
              'data': {
                'result': {
                  'tag': [
                    {'term': suggestion, 'name': suggestion},
                  ],
                },
              },
            },
          ),
        );
        return response;
      };
    }

    final beforeClear = await startRequest();
    search.clear();
    search.controller.text = term;
    await beforeClear('stale after clear');
    expect(search.searchSuggestList, isEmpty);

    final beforeDisable = await startRequest();
    await GStorage.setting.put(SettingBoxKey.searchSuggestion, false);
    await GStorage.setting.put(SettingBoxKey.searchSuggestion, true);
    await beforeDisable('stale after disabling');
    expect(search.searchSuggestList, isEmpty);

    final older = await startRequest();
    final newer = await startRequest();
    await newer('current');
    await older('stale response');
    expect(search.searchSuggestList.single.term, 'current');
  });
}
