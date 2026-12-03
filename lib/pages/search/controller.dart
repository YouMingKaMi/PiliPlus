import 'dart:async';

import 'package:PiliPlus/common/widgets/dialog/dialog.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/http/search.dart';
import 'package:PiliPlus/models/search/suggest.dart';
import 'package:PiliPlus/utils/app_scheme.dart';
import 'package:PiliPlus/utils/extension/get_ext.dart';
import 'package:PiliPlus/utils/id_utils.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stream_transform/stream_transform.dart';

mixin DebounceStreamMixin<T> {
  final Duration duration = const Duration(milliseconds: 200);
  StreamController<T>? ctr;
  StreamSubscription<T>? _sub;
  void onValueChanged(T value);

  void subInit() {
    _sub = (ctr = StreamController<T>()).stream
        .debounce(duration, trailing: true)
        .listen(onValueChanged);
  }

  void subDispose() {
    _sub?.cancel();
    ctr?.close();
    _sub = null;
    ctr = null;
  }
}

abstract class DebounceStreamState<T extends StatefulWidget, S> extends State<T>
    with DebounceStreamMixin<S> {
  @override
  void dispose() {
    subDispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    subInit();
  }
}

class BaseSearchController extends GetxController {
  final historyList = List<String>.from(
    GStorage.historyWord.get('cacheList') ?? const <String>[],
  ).obs;

  final recordSearchHistory = Pref.recordSearchHistory.obs;
  late final StreamSubscription<dynamic> _recordHistorySubscription;

  @override
  void onInit() {
    super.onInit();
    _recordHistorySubscription = GStorage.setting
        .watch(key: SettingBoxKey.recordSearchHistory)
        .listen((_) => recordSearchHistory.value = Pref.recordSearchHistory);
  }

  @override
  void onClose() {
    _recordHistorySubscription.cancel();
    super.onClose();
  }
}

class SSearchController extends GetxController
    with DebounceStreamMixin<String> {
  SSearchController(this.tag, {this.initialText});
  final String tag;
  final String? initialText;

  final searchFocusNode = FocusNode();
  final controller = TextEditingController();
  final _baseCtr = Get.putOrFind(BaseSearchController.new);

  int initIndex = 0;

  // uid
  final RxBool showUidBtn = false.obs;

  // history
  RxBool get recordSearchHistory => _baseCtr.recordSearchHistory;
  RxList<String> get historyList => _baseCtr.historyList;

  // suggestion
  final searchSuggestList = <SearchSuggestItem>[].obs;
  late final StreamSubscription<dynamic> _suggestionSubscription;

  @override
  void onInit() {
    super.onInit();
    subInit();
    _suggestionSubscription = GStorage.setting
        .watch(key: SettingBoxKey.searchSuggestion)
        .listen((_) {
          if (!Pref.searchSuggestion) searchSuggestList.clear();
        });
    if (initialText case final text?) {
      controller.text = text;
      onChange(text);
    }
  }

  void validateUid() {
    showUidBtn.value = IdUtils.digitOnlyRegExp.hasMatch(controller.text);
  }

  void onChange(String value) {
    validateUid();
    searchSuggestList.clear();
    if (Pref.searchSuggestion && value.trim().isNotEmpty) {
      ctr!.add(value);
    }
  }

  void clear() {
    controller.clear();
    onChange('');
    searchFocusNode.requestFocus();
  }

  // 搜索
  Future<void> submit() async {
    final input = controller.text;
    final text = input.trim();
    if (text.isEmpty) return;

    if (await PiliScheme.routePushFromUrl(text, selfHandle: true)) {
      return;
    }
    if (isClosed || controller.text != input) return;

    if (recordSearchHistory.value) {
      final index = historyList.indexOf(text);
      if (index != 0) {
        if (index != -1) historyList.removeAt(index);
        historyList.insert(0, text);
        GStorage.historyWord.put('cacheList', historyList.toList());
      }
    }

    searchFocusNode.unfocus();
    Get.toNamed(
      '/searchResult',
      parameters: {'tag': tag, 'keyword': text},
      arguments: {'initIndex': initIndex, 'fromSearch': true},
    )?.then((val) {
      if (isClosed || val != true) return;
      searchFocusNode.requestFocus();
      onValueChanged(controller.text);
    });
  }

  void onClickKeyword(String keyword) {
    controller.text = keyword;
    validateUid();
    searchSuggestList.clear();
    submit();
  }

  @override
  Future<void> onValueChanged(String value) async {
    if (isClosed || !Pref.searchSuggestion || controller.text != value) return;
    final term = value.trim();
    if (term.isEmpty) return;
    final res = await SearchHttp.searchSuggest(term: term);
    if (isClosed || !Pref.searchSuggestion || controller.text != value) return;
    searchSuggestList.assignAll(switch (res) {
      Success(:final response) =>
        response.tag?.where((item) => item.term?.isNotEmpty == true) ??
            const [],
      _ => const [],
    });
  }

  void onLongSelect(String word) {
    historyList.remove(word);
    GStorage.historyWord.put('cacheList', historyList.toList());
  }

  void onClearHistory() {
    showConfirmDialog(
      context: Get.context!,
      title: const Text('确定清空搜索历史？'),
      onConfirm: () {
        historyList.clear();
        GStorage.historyWord.delete('cacheList');
      },
    );
  }

  @override
  void onClose() {
    _suggestionSubscription.cancel();
    subDispose();
    searchFocusNode.dispose();
    controller.dispose();
    super.onClose();
  }
}
