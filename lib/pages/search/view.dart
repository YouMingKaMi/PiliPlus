import 'dart:convert';
import 'dart:math' as math;

import 'package:PiliPlus/common/widgets/dialog/export_import.dart';
import 'package:PiliPlus/common/widgets/disabled_icon.dart';
import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/common/widgets/view_insets_safe_area.dart';
import 'package:PiliPlus/pages/search/controller.dart';
import 'package:PiliPlus/pages/search/widgets/search_text.dart';
import 'package:PiliPlus/services/account_service.dart';
import 'package:PiliPlus/utils/em.dart' show Em;
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:PiliPlus/utils/utils.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => widget.embedded;

  final _tag = Utils.generateRandomString(6);
  late final SSearchController _searchController;
  late final AccountService _accountService = Get.find<AccountService>();
  late ThemeData theme;
  late EdgeInsets padding;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _searchController = Get.put(
      SSearchController(
        _tag,
        initialText: widget.embedded ? null : Get.parameters['text'],
      ),
      tag: _tag,
    );
    _searchController.searchFocusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (!mounted) return;
    final focused = _searchController.searchFocusNode.hasFocus;
    if (focused != _isFocused) {
      setState(() => _isFocused = focused);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    theme = Theme.of(context);
    padding = MediaQuery.viewPaddingOf(context);
  }

  @override
  void dispose() {
    _searchController.searchFocusNode.removeListener(_onFocusChange);
    Get.delete<SSearchController>(tag: _tag);
    super.dispose();
  }

  void _openAuthRoute(String route, String label) {
    if (_accountService.isLogin.value) {
      Get.toNamed(route);
    } else {
      SmartDialog.showToast('请先登录后查看$label');
      Get.toNamed('/loginPage');
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.embedded ? _buildFocusHome(context) : _buildStandalone(context);
  }

  // ---------------------------------------------------------------------------
  // 1. Embedded Focus Home: Optically Centered Minimalist Search Stage
  // ---------------------------------------------------------------------------
  Widget _buildFocusHome(BuildContext context) {
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isPureBlack = isDark && colorScheme.surface == Colors.black;
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final hasBottomNav = !Pref.useSideBar && MediaQuery.isPortraitOf(context);

    return SimpleScaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () {
          if (_searchController.searchFocusNode.hasFocus) {
            _searchController.searchFocusNode.unfocus();
          }
        },
        child: DecoratedBox(
          decoration: isPureBlack
              ? const BoxDecoration()
              : BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.52),
                    radius: 1.05,
                    colors: [
                      colorScheme.primary.withValues(alpha: isDark ? 0.08 : 0.06),
                      colorScheme.surface.withValues(alpha: 0),
                    ],
                  ),
                ),
          child: ViewInsetsSafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _searchController.controller,
                  builder: (context, textValue, _) {
                    final hasText = textValue.text.trim().isNotEmpty;
                    final keyboardOpen = viewInsetsBottom > 0;
                    final isActive = _isFocused || keyboardOpen || hasText;

                    final bottomReserve = keyboardOpen
                        ? 24.0
                        : padding.bottom + (hasBottomNav ? 96.0 : 28.0);
                    final usableHeight = math.max(
                      constraints.maxHeight - bottomReserve,
                      260.0,
                    );
                    final idleTopGap = (usableHeight * 0.21).clamp(36.0, 168.0);

                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: CustomScrollView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          physics: const BouncingScrollPhysics(
                            parent: AlwaysScrollableScrollPhysics(),
                          ),
                          slivers: [
                            SliverToBoxAdapter(
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 260),
                                curve: Curves.easeOutCubic,
                                height: isActive ? 14 : idleTopGap,
                              ),
                            ),
                            SliverToBoxAdapter(
                              child: AnimatedSize(
                                duration: const Duration(milliseconds: 240),
                                curve: Curves.easeOutCubic,
                                alignment: Alignment.bottomCenter,
                                child: isActive
                                    ? const SizedBox(width: double.infinity)
                                    : _buildBrandHero(colorScheme),
                              ),
                            ),
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 20),
                                child: _buildSearchCapsule(
                                  colorScheme: colorScheme,
                                  isDark: isDark,
                                  hasText: hasText,
                                  autofocus: false,
                                ),
                              ),
                            ),
                            SliverToBoxAdapter(
                              child: AnimatedSize(
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOutCubic,
                                alignment: Alignment.topCenter,
                                child: hasText
                                    ? const SizedBox(width: double.infinity)
                                    : _buildQuickAccessDock(colorScheme, isDark),
                              ),
                            ),
                            _buildSearchSuggest(isEmbedded: true),
                            _buildHistory(isEmbedded: true),
                            SliverPadding(
                              padding: EdgeInsets.only(bottom: bottomReserve),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBrandHero(ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: colorScheme.primary.withValues(alpha: 0.18),
                width: 1,
              ),
            ),
            child: Center(
              child: CustomPaint(
                size: const Size(30, 30),
                painter: _FocusTvPainter(color: colorScheme.primary),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                '哔哩哔哩',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '专注',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    height: 1.1,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '只搜你想看的内容',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.72),
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchCapsule({
    required ColorScheme colorScheme,
    required bool isDark,
    required bool hasText,
    required bool autofocus,
  }) {
    final fillColor = isDark
        ? colorScheme.surfaceContainerHigh
        : colorScheme.surfaceContainerLowest;
    final borderColor = _isFocused
        ? colorScheme.primary.withValues(alpha: 0.85)
        : colorScheme.outlineVariant.withValues(alpha: isDark ? 0.45 : 0.65);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      height: 56,
      decoration: BoxDecoration(
        color: fillColor,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: borderColor,
          width: _isFocused ? 1.5 : 1.0,
        ),
        boxShadow: [
          if (_isFocused)
            BoxShadow(
              color: colorScheme.primary.withValues(alpha: isDark ? 0.16 : 0.12),
              blurRadius: 18,
              spreadRadius: 1,
              offset: const Offset(0, 4),
            )
          else
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.06),
              blurRadius: isDark ? 14 : 18,
              offset: const Offset(0, 5),
            ),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 18),
          Icon(
            Icons.search_rounded,
            size: 22,
            color: _isFocused
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant.withValues(alpha: 0.75),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              autofocus: autofocus,
              focusNode: _searchController.searchFocusNode,
              controller: _searchController.controller,
              textInputAction: TextInputAction.search,
              onChanged: _searchController.onChange,
              onSubmitted: (_) => _searchController.submit(),
              style: TextStyle(
                fontSize: 15.5,
                color: colorScheme.onSurface,
              ),
              decoration: InputDecoration(
                isDense: true,
                hintText: '搜索视频、UP 主或 BV 号',
                hintStyle: TextStyle(
                  fontSize: 15,
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          Obx(
            () => _searchController.showUidBtn.value
                ? Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: ActionChip(
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      side: BorderSide.none,
                      backgroundColor: colorScheme.secondaryContainer,
                      avatar: Icon(
                        Icons.person_outline_rounded,
                        size: 15,
                        color: colorScheme.onSecondaryContainer,
                      ),
                      label: Text(
                        'UID',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSecondaryContainer,
                        ),
                      ),
                      onPressed: () => Get.toNamed(
                        '/member?mid=${_searchController.controller.text.trim()}',
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          if (hasText) ...[
            IconButton(
              tooltip: '清空',
              visualDensity: VisualDensity.compact,
              onPressed: _searchController.clear,
              icon: Icon(
                Icons.close_rounded,
                size: 19,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 7),
              child: Material(
                color: colorScheme.primary,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _searchController.submit,
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 20,
                      color: colorScheme.onPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ] else
            const SizedBox(width: 14),
        ],
      ),
    );
  }

  Widget _buildQuickAccessDock(ColorScheme colorScheme, bool isDark) {
    final items = [
      (
        icon: Icons.star_outline_rounded,
        label: '收藏',
        onTap: () => _openAuthRoute('/fav', '收藏'),
      ),
      (
        icon: Icons.history_rounded,
        label: '历史',
        onTap: () => _openAuthRoute('/history', '观看历史'),
      ),
      (
        icon: Icons.watch_later_outlined,
        label: '稍后再看',
        onTap: () => _openAuthRoute('/later', '稍后再看'),
      ),
    ];

    final cardBg = isDark
        ? colorScheme.surfaceContainerLow
        : colorScheme.surfaceContainerLow.withValues(alpha: 0.75);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
      child: Row(
        spacing: 10,
        children: items
            .map(
              (item) => Expanded(
                child: Material(
                  color: cardBg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: colorScheme.outlineVariant.withValues(
                        alpha: isDark ? 0.28 : 0.4,
                      ),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: item.onTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 8,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 6,
                        children: [
                          Icon(
                            item.icon,
                            size: 21,
                            color: colorScheme.primary,
                          ),
                          Text(
                            item.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. Standalone /search Route (opened from SearchResultPage AppBar)
  // ---------------------------------------------------------------------------
  Widget _buildStandalone(BuildContext context) {
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    return SimpleScaffold(
      appBar: AppBar(
        primary: true,
        automaticallyImplyLeading: true,
        titleSpacing: 0,
        toolbarHeight: 62,
        shape: Border(
          bottom: BorderSide(
            color: theme.dividerColor.withValues(alpha: 0.08),
            width: 1,
          ),
        ),
        title: Padding(
          padding: const EdgeInsets.only(right: 14),
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: _searchController.controller,
            builder: (context, textValue, _) {
              final hasText = textValue.text.trim().isNotEmpty;
              return Container(
                height: 42,
                decoration: BoxDecoration(
                  color: isDark
                      ? colorScheme.surfaceContainerHigh
                      : colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(21),
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 14),
                    Expanded(
                      child: TextField(
                        autofocus: true,
                        focusNode: _searchController.searchFocusNode,
                        controller: _searchController.controller,
                        textInputAction: TextInputAction.search,
                        onChanged: _searchController.onChange,
                        onSubmitted: (_) => _searchController.submit(),
                        style: TextStyle(
                          fontSize: 15,
                          color: colorScheme.onSurface,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: '搜索视频、UP 主或 BV 号',
                          hintStyle: TextStyle(
                            fontSize: 14.5,
                            color: colorScheme.onSurfaceVariant.withValues(
                              alpha: 0.65,
                            ),
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                    Obx(
                      () => _searchController.showUidBtn.value
                          ? IconButton(
                              tooltip: 'UID搜索用户',
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.person_outline, size: 20),
                              onPressed: () => Get.toNamed(
                                '/member?mid=${_searchController.controller.text.trim()}',
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    if (hasText)
                      IconButton(
                        tooltip: '清空',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.close_rounded, size: 19),
                        onPressed: _searchController.clear,
                      ),
                    IconButton(
                      tooltip: '搜索',
                      visualDensity: VisualDensity.compact,
                      onPressed: _searchController.submit,
                      icon: Icon(
                        Icons.search_rounded,
                        size: 21,
                        color: colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
      body: Padding(
        padding: EdgeInsets.only(left: padding.left, right: padding.right),
        child: ViewInsetsSafeArea(
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              _buildSearchSuggest(isEmbedded: false),
              _buildHistory(isEmbedded: false),
              SliverPadding(padding: EdgeInsets.only(bottom: padding.bottom + 24)),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 3. Shared Live Search Suggestions & Search History
  // ---------------------------------------------------------------------------
  Widget _buildSearchSuggest({required bool isEmbedded}) {
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    return Obx(() {
      final list = _searchController.searchSuggestList;
      if (list.isEmpty) {
        return const SliverToBoxAdapter();
      }

      Widget buildRow(int index) {
        final item = list[index];
        return InkWell(
          onTap: () => _searchController.onClickKeyword(item.term!),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            child: Row(
              children: [
                Icon(
                  Icons.search_rounded,
                  size: 17,
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.65),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: Em.regTitle(item.textRich)
                          .map(
                            (e) => TextSpan(
                              text: e.text,
                              style: e.isEm
                                  ? TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: colorScheme.primary,
                                    )
                                  : TextStyle(color: colorScheme.onSurface),
                            ),
                          )
                          .toList(),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        );
      }

      if (isEmbedded) {
        return SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
          sliver: SliverToBoxAdapter(
            child: Material(
              color: isDark
                  ? colorScheme.surfaceContainerLow
                  : colorScheme.surfaceContainerLowest,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.35),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (int i = 0; i < list.length; i++) ...[
                    if (i > 0)
                      Divider(
                        height: 1,
                        indent: 45,
                        color: colorScheme.outlineVariant.withValues(alpha: 0.25),
                      ),
                    buildRow(i),
                  ],
                ],
              ),
            ),
          ),
        );
      }

      return SliverList.builder(
        itemCount: list.length,
        itemBuilder: (_, index) => buildRow(index),
      );
    });
  }

  Widget _buildHistory({required bool isEmbedded}) {
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    return Obx(() {
      final list = _searchController.historyList;
      if (list.isEmpty) {
        return const SliverToBoxAdapter();
      }
      final muted = colorScheme.onSurfaceVariant;
      final horizontalPad = isEmbedded ? 22.0 : 16.0;
      return SliverPadding(
        padding: EdgeInsets.fromLTRB(
          horizontalPad,
          isEmbedded ? 18 : 12,
          horizontalPad,
          20,
        ),
        sliver: SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    '最近搜索',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: muted,
                    ),
                  ),
                  const SizedBox(width: 6),
                  _recordBtn,
                  _exportBtn,
                  const Spacer(),
                  TextButton.icon(
                    style: const ButtonStyle(
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: WidgetStatePropertyAll(
                        EdgeInsets.symmetric(horizontal: 8),
                      ),
                    ),
                    onPressed: _searchController.onClearHistory,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 16,
                      color: muted.withValues(alpha: 0.8),
                    ),
                    label: Text(
                      '清空',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1,
                        color: muted.withValues(alpha: 0.8),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: list
                    .map(
                      (word) => SearchText(
                        text: word,
                        onTap: _searchController.onClickKeyword,
                        onLongPress: _searchController.onLongSelect,
                        bgColor: isDark
                            ? colorScheme.surfaceContainerHigh
                            : colorScheme.surfaceContainerLow,
                        borderRadius: const BorderRadius.all(
                          Radius.circular(999),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 7,
                        ),
                        fontSize: 13.5,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget get _recordBtn => Obx(() {
    bool enable = _searchController.recordSearchHistory.value;
    return IconButton(
      iconSize: 18,
      tooltip: enable ? '记录搜索' : '无痕搜索',
      icon: DisabledIcon(
        disable: !enable,
        child: Icon(
          Icons.history_rounded,
          color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.72),
        ),
      ),
      style: const ButtonStyle(
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: WidgetStatePropertyAll(EdgeInsets.zero),
      ),
      onPressed: () {
        enable = !enable;
        _searchController.recordSearchHistory.value = enable;
        GStorage.setting.put(SettingBoxKey.recordSearchHistory, enable);
      },
    );
  });

  Widget get _exportBtn => IconButton(
    iconSize: 18,
    tooltip: '导入/导出历史记录',
    icon: Icon(
      Icons.import_export_outlined,
      color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.72),
    ),
    style: const ButtonStyle(
      visualDensity: VisualDensity.compact,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: WidgetStatePropertyAll(EdgeInsets.zero),
    ),
    onPressed: () => showImportExportDialog<List>(
      context,
      title: '历史记录',
      localFileName: () => 'search',
      onExport: () => jsonEncode(_searchController.historyList),
      onImport: (json) {
        final list = List<String>.from(json);
        _searchController.historyList.value = list;
        GStorage.historyWord.put('cacheList', list);
      },
    ),
  );
}

class _FocusTvPainter extends CustomPainter {
  const _FocusTvPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.08
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Antennas & rounded TV body
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.14,
        size.height * 0.29,
        size.width * 0.72,
        size.height * 0.54,
      ),
      Radius.circular(size.width * 0.15),
    );
    canvas
      ..drawLine(
        Offset(size.width * 0.34, size.height * 0.16),
        Offset(size.width * 0.45, size.height * 0.28),
        stroke,
      )
      ..drawLine(
        Offset(size.width * 0.66, size.height * 0.16),
        Offset(size.width * 0.55, size.height * 0.28),
        stroke,
      )
      ..drawRRect(bodyRect, stroke);

    // Minimalist eyes
    final eyePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.09
      ..strokeCap = StrokeCap.round;

    canvas
      ..drawLine(
        Offset(size.width * 0.37, size.height * 0.51),
        Offset(size.width * 0.37, size.height * 0.61),
        eyePaint,
      )
      ..drawLine(
        Offset(size.width * 0.63, size.height * 0.51),
        Offset(size.width * 0.63, size.height * 0.61),
        eyePaint,
      );
  }

  @override
  bool shouldRepaint(covariant _FocusTvPainter oldDelegate) =>
      oldDelegate.color != color;
}
