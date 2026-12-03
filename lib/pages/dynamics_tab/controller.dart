import 'package:PiliPlus/http/dynamics.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/http/msg.dart';
import 'package:PiliPlus/http/video.dart';
import 'package:PiliPlus/models/common/dynamic/dynamics_type.dart';
import 'package:PiliPlus/models/dynamics/result.dart';
import 'package:PiliPlus/pages/common/common_controller.dart';
import 'package:PiliPlus/pages/common/common_list_controller.dart';
import 'package:PiliPlus/pages/dynamics/controller.dart';
import 'package:PiliPlus/pages/main/controller.dart';
import 'package:PiliPlus/services/account_service.dart';
import 'package:PiliPlus/utils/accounts.dart';
import 'package:PiliPlus/utils/extension/scroll_controller_ext.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';

class DynamicsTabController
    extends CommonListController<DynamicsDataModel, DynamicItemModel>
    with AccountMixin, RefreshImplMixin {
  DynamicsTabController({
    required this.dynamicsType,
    required this.dynamicsController,
  });
  final DynamicsTabType dynamicsType;

  String? offset;
  int _followRevision = VideoHttp.relationRevision;
  bool _reloadPending = false;

  late final mainController = Get.find<MainController>();
  final DynamicsController dynamicsController;

  @override
  bool get endIfNullOrEmpty => false;

  @override
  void onInit() {
    super.onInit();
    queryData();
  }

  @override
  Future<void> onRefresh() {
    if (dynamicsType == .all && !dynamicsController.isStandalone) {
      mainController.setDynCount();
    }
    offset = null;
    return super.onRefresh();
  }

  void refreshAfterFollowChange() {
    final revision = VideoHttp.relationRevision;
    if (_followRevision == revision) return;
    _followRevision = revision;
    onReload();
  }

  @override
  List<DynamicItemModel>? getDataList(DynamicsDataModel response) {
    offset = response.offset;
    isEnd = response.hasMore != true;
    return response.items;
  }

  @override
  Future<LoadingState<DynamicsDataModel>> customGetData() async {
    final account = Accounts.main;
    if (!account.isLogin) {
      return const Error('登录后查看关注动态');
    }
    final hostMid = dynamicsController.hostMid;
    if (dynamicsType == .up && hostMid <= 0) {
      return const Error('请从关注列表中选择 UP 主');
    }
    final response = await DynamicsHttp.followDynamic(
      offset: offset,
      type: dynamicsType,
      hostMid: hostMid,
      tempBannedList: dynamicsController.tempBannedList,
    );
    return _reloadPending || !identical(account, Accounts.main)
        ? const Error(null)
        : response;
  }

  @override
  bool handleError(String? errMsg) => _reloadPending;

  @override
  Future<void> queryData([bool isRefresh = true]) async {
    if (isLoading || (!isRefresh && isEnd)) return;
    await super.queryData(isRefresh);
    if (_reloadPending && !isClosed) {
      _reloadPending = false;
      await onReload();
    }
  }

  Future<void> onRemove(int index, dynamic dynamicId) async {
    final res = await MsgHttp.removeDynamic(dynIdStr: dynamicId);
    if (res.isSuccess) {
      loadingState
        ..value.data!.removeAt(index)
        ..refresh();
      SmartDialog.showToast('删除成功');
    } else {
      res.toast();
    }
  }

  @override
  Future<void> onReload() {
    scrollController.jumpToTop();
    if (isLoading) {
      _reloadPending = true;
      loadingState.value = LoadingState.loading();
      return Future.value();
    }
    return super.onReload();
  }

  void onBlock(int index, int mid) {
    dynamicsController.tempBannedList.add(mid);
    if (dynamicsType != .up) {
      loadingState
        ..value.data!.removeAt(index)
        ..refresh();
    }
  }

  void onUnfold(DynamicItemModel item) {
    final ids = item.modules.moduleFold?.ids?.toSet();
    final items = loadingState.value.dataOrNull;
    if (ids == null || items == null) return;
    for (final entry in items) {
      if (ids.contains(entry.idStr?.toString())) entry.visible = true;
    }
    item.modules.moduleFold = null;
    loadingState.refresh();
  }

  @override
  void onChangeAccount(bool isLogin) => onReload();
}
