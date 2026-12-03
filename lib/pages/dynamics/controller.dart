import 'dart:async';

import 'package:PiliPlus/http/dynamics.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/http/video.dart';
import 'package:PiliPlus/models/common/dynamic/dynamics_type.dart';
import 'package:PiliPlus/models/dynamics/up.dart';
import 'package:PiliPlus/pages/common/common_data_controller.dart';
import 'package:PiliPlus/pages/dynamics_tab/controller.dart';
import 'package:PiliPlus/services/account_service.dart';
import 'package:PiliPlus/utils/accounts.dart';
import 'package:PiliPlus/utils/extension/scroll_controller_ext.dart';
import 'package:PiliPlus/utils/extension/string_ext.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart' show TabController;

class DynamicsController
    extends CommonDataController<FollowUpModel, FollowUpModel>
    with GetSingleTickerProviderStateMixin, AccountMixin {
  DynamicsController({this.routeTag});

  final String? routeTag;
  bool get isStandalone => routeTag != null;
  String tabTag(DynamicsTabType type) =>
      routeTag == null ? type.name : '$routeTag:${type.name}';

  late final TabController tabController;

  final Set<int> tempBannedList = <int>{};

  String? _offset;
  late int _page = 1;
  late bool _isEnd = false;
  Set<UpItem>? _cacheUpList;
  late int hostMid = -1, currentMid = -1;
  late final _showAllUp = Pref.dynamicsShowAllFollowedUp;
  int _followRevision = VideoHttp.relationRevision;
  bool _reloadPending = false;

  final upPanelPosition = Pref.upPanelPosition;

  @override
  final AccountService accountService = Get.find<AccountService>();

  DynamicsTabController? get controller {
    try {
      return Get.find<DynamicsTabController>(
        tag: tabTag(DynamicsTabType.followingTabs[tabController.index]),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  void onInit() {
    super.onInit();
    tabController = TabController(
      vsync: this,
      length: DynamicsTabType.followingTabs.length,
      initialIndex: DynamicsTabType.followingTabs.indexOf(
        Pref.defaultDynamicType,
      ),
    )..addListener(refreshAfterFollowChange);
    queryData();
  }

  void refreshAfterFollowChange() {
    final revision = VideoHttp.relationRevision;
    if (_followRevision != revision) {
      final selectedUpUnfollowed =
          VideoHttp.wasUnfollowedSince(currentMid, _followRevision) ||
          VideoHttp.wasUnfollowedSince(hostMid, _followRevision);
      _followRevision = revision;
      if (selectedUpUnfollowed) {
        currentMid = hostMid = -1;
        _jumpToTab(-1);
      }
      _reloadFollowedCreators();
    }
    controller?.refreshAfterFollowChange();
  }

  void _jumpToTab(int mid) {
    tabController.index = mid == -1
        ? 0
        : DynamicsTabType.followingTabs.indexOf(.up);
  }

  void onSelectUp(int mid) {
    if (currentMid == mid) {
      _jumpToTab(mid);
      if (mid == -1) {
        singleRefresh();
      }
      controller?.onReload();
      return;
    }

    if (mid != -1) {
      hostMid = mid;
      try {
        Get.find<DynamicsTabController>(
          tag: tabTag(.up),
        ).onReload();
      } catch (_) {}
    }

    currentMid = mid;
    _jumpToTab(mid);
  }

  Future<void> singleRefresh() {
    if (_showAllUp) {
      _page = 1;
      _cacheUpList = null;
    }
    _offset = null;
    _isEnd = false;
    return super.onRefresh();
  }

  @override
  Future<void> onRefresh() {
    final controller = this.controller;
    if (controller != null) {
      singleRefresh();
      return controller.onRefresh();
    }
    return singleRefresh();
  }

  @override
  Future<void> showRefresh() {
    final controller = this.controller;
    if (controller != null) {
      singleRefresh();
      return controller.showRefresh();
    }
    return singleRefresh();
  }

  @override
  void animateToTop() {
    controller?.animateToTop();
    scrollController.animToTop();
  }

  @override
  void toTopOrRefresh() {
    final ctr = controller;
    if (ctr?.scrollController.hasClients == true) {
      if (ctr!.scrollController.position.pixels == 0) {
        if (scrollController.hasClients &&
            scrollController.position.pixels != 0) {
          scrollController.animToTop();
        }
        EasyThrottle.throttle(
          'topOrRefresh',
          const Duration(milliseconds: 500),
          showRefresh,
        );
      } else {
        animateToTop();
      }
    } else {
      super.toTopOrRefresh();
    }
  }

  @override
  void onClose() {
    tabController.dispose();
    super.onClose();
  }

  @override
  void onChangeAccount(bool isLogin) {
    hostMid = currentMid = -1;
    tempBannedList.clear();
    _jumpToTab(-1);
    _reloadFollowedCreators();
  }

  void _reloadFollowedCreators() {
    loadingState.value = LoadingState.loading();
    if (isLoading) {
      _reloadPending = true;
    } else {
      singleRefresh();
    }
  }

  @override
  Future<LoadingState<FollowUpModel>> customGetData() async {
    final account = Accounts.main;
    if (!account.isLogin) {
      return const Error('登录后查看关注动态');
    }
    final LoadingState<FollowUpModel> response;
    if (_offset == null) {
      response = await DynamicsHttp.followUp();
    } else if (_showAllUp) {
      response = await DynamicsHttp.followings(
        vmid: account.mid,
        pn: _page,
        orderType: 'attention',
        ps: 50,
      );
    } else {
      response = await DynamicsHttp.dynUpList(_offset);
    }
    return _reloadPending || !identical(account, Accounts.main)
        ? const Error(null)
        : response;
  }

  @override
  bool handleError(String? errMsg) => _reloadPending;

  @override
  Future<void> queryData([bool isRefresh = true]) async {
    if (isLoading || (!isRefresh && _isEnd)) return;
    await super.queryData(isRefresh);
    if (_reloadPending && !isClosed) {
      _reloadPending = false;
      await singleRefresh();
    }
  }

  @override
  bool customHandleResponse(bool isRefresh, Success<FollowUpModel> response) {
    final res = response.response;

    if (_showAllUp) {
      if (res.upList?.isNotEmpty != true) {
        _isEnd = true;
      }
    } else {
      _offset = res.offset;
      if (res.hasMore != true || _offset.isNullOrEmpty) {
        _isEnd = true;
      }
    }

    if (isRefresh) {
      if (_showAllUp) {
        _offset = '';
        _cacheUpList = res.upList?.toSet();
      }
      loadingState.value = response;
    } else {
      if (_showAllUp) {
        _page++;
      }

      if (res.upList case final upList? when upList.isNotEmpty) {
        if (_showAllUp && _cacheUpList != null) {
          upList.removeWhere(_cacheUpList!.contains);
        }
        loadingState
          ..value.data.addAllUpList(upList)
          ..refresh();
      }
    }

    return true;
  }
}
