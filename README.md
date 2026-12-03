<div align="center">
  <img width="140" height="140" src="assets/images/logo/logo.png" alt="PiliPlus Focus Logo" />
  <h1>PiliPlus 专注版 (Focus)</h1>
  <p>中文 | <a href="README.en.md">English</a></p>
  <p><strong>一个无算法推送、只由自己意识驱动的第三方 B 站（BiliBili）客户端</strong></p>
  <p>基于开源项目 <a href="https://github.com/bggRGjQaUbCoE/PiliPlus">PiliPlus (v2.2.1)</a> 深度裁剪与界面重构 · 主打 Android 专注使用体验</p>
</div>

---

## 这是什么？

如果你打开 B 站时经常遇到这种情况：
> 本来只想查一个教程或看某个关注 UP 主的新视频，结果一进首页就被算法推荐流、热搜词和各种红点吸走半小时注意力……

**PiliPlus 专注版**就是为解决这个问题而做的定制客户端。  
它基于 Flutter 开源第三方 B 站客户端 **PiliPlus** 改造，天生没有官方 App 的会员购、开屏广告、游戏中心等臃肿模块；在此基础上进一步**砍掉首页推荐流与热搜诱导**，把整个 App 精简为「**主动搜索 + 关注动态 + 个人收藏/历史**」的纯净工具。

---

## 它现在长什么样？

整个应用只有 **3 个底部标签页**，打开即可用，没有信息流轰炸：

1. **搜索（默认启动页）**
   - 光学居中的极简专注界面，自动适配浅色、深色、纯黑 OLED 及 Material You 动态取色主题。
   - **零热搜干扰**：没有默认热搜占位词，没有热搜排行榜，也没有首页瀑布流。
   - 支持直接搜关键词、UP 主、粘贴视频链接 / BV 号，输入纯数字自动弹出 **UID 直达** 按钮。
   - 搜索框正下方提供 **「收藏」「历史」「稍后再看」** 三个一键快捷入口。
   - 点击输入时搜索框平滑上移，下方紧贴实时搜索建议与本地「最近搜索」记录（支持无痕不记录与一键清空）。

2. **动态**
   - 仅保留你已关注 UP 主的动态（支持「全部 / 投稿 / 专栏 / 按 UP 筛选」）。
   - 过滤掉动态流中混入的未关注推荐内容，并移除顶栏残留的「关注直播」等分心入口。

3. **我的**
   - 集中管理账号登录/切换、**离线缓存**、**观看记录**、**我的收藏**、**稍后再看**、**我的订阅**以及完整的播放与外观设置。

4. **视频播放页（保留完整观看体验）**
   - 完整保留 PiliPlus 原生播放器能力：高画质/音质选择、弹幕、评论区、倍速、手势调节、后台播放、画中画（PiP）、空降助手（SponsorBlock）、离线缓存等。
   - 视频下方的「相关推荐视频」**默认关闭**以防连环刷视频；如果你需要看相关视频，可随时在 **设置 → 播放设置 → 视频页显示相关视频** 中重新打开。

---

## 与原版 PiliPlus（v2.2.1）的主要区别

| 维度 | 原版 PiliPlus | PiliPlus 专注版（本仓库） |
| :--- | :--- | :--- |
| **默认首页** | 推荐视频流 + 热门 + 番剧 + 直播多标签 | **光学居中极简搜索页** + 收藏/历史/稍后再看快捷卡片 |
| **底部导航栏** | 首页 / 动态 / 媒体库（可配热门、番剧等） | 精简固定为 **搜索 / 动态 / 我的** 3 项 |
| **搜索页** | 带默认热搜词、热搜榜、搜索发现 | **彻底移除热搜词与热搜榜**，仅保留搜索建议与本地搜索历史 |
| **动态页** | 含番剧/直播等入口，不过滤未关注推荐项 | 仅保留关注动态，过滤未关注推送并限制自动补页上限防风控，移除关注直播入口 |
| **视频相关推荐** | 默认开启 | **默认关闭**（可在设置中手动重新开启） |
| **外部深链** | 可拉起直播广场与排行榜 | 拦截 `bilibili://livearea` 与 `bilibili://rank` 入口 |
| **安装包共存** | `com.example.piliplus` | 独立包名 `com.example.piliplus.focus`，可与原版 PiliPlus 及官方 B 站共存 |
| **已修复隐患** | — | 修复专注改版中独立动态页控制器泄漏、动态过滤误杀自身/空值动态与无上限翻页问题 |

---

## 构建与安装

### 方式一：本地编译 Android APK

本项目基于上游 PiliPlus 2.2.1 的工具链，依赖 **Flutter 3.47.9** 与 Android SDK / NDK，并在编译前需应用上游对 Flutter SDK 与 `material_ui` 的补丁（见 `lib/scripts/patch.ps1`）：

```bash
# 1. 准备 Flutter 3.47.9 并应用 Android 平台补丁（参考 lib/scripts/patch.ps1）
# 2. 拉取依赖
flutter pub get

# 3. 编译 arm64-v8a 发布版 APK
flutter build apk --release --target-platform android-arm64 --no-pub
```

产物输出路径：`build/app/outputs/flutter-apk/app-release.apk`。

### 方式二：GitHub Actions 云端构建

仓库保留了 `.github/workflows/build.yml`，可在 GitHub 仓库的 **Actions → Build → Run workflow** 中手动触发云端编译并下载对应架构的 APK。

---

## 致谢与声明

- 本项目基于 [bggRGjQaUbCoE/PiliPlus](https://github.com/bggRGjQaUbCoE/PiliPlus) 二次定制，遵循原项目 **GPL-3.0** 开源协议。
- 致敬上游及原作者：[guozhigq/pilipala](https://github.com/guozhigq/pilipala)、[orz12/PiliPalaX](https://github.com/orz12/PiliPalaX)、[bggRGjQaUbCoE/PiliPlus](https://github.com/bggRGjQaUbCoE/PiliPlus) 及 [bilibili-API-collect](https://github.com/SocialSisterYi/bilibili-API-collect)、[media-kit](https://github.com/media-kit/media-kit) 等开源社区项目。
- 本项目仅用于个人学习与自用体验优化，不提供任何破解或绕过付费限制的功能。
