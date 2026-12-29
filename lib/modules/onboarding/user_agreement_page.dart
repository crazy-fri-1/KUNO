import '../../core/build_flags.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/layout/page_layout.dart';
import '../../main.dart' show requestPermissions;
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:md3music/providers/theme_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../widgets/scroll_aware_app_bar.dart';
import '../player/car_mode_panel.dart';

/// 用户协议页（首次启动展示）。
///
/// 协议正文以静态文本形式内嵌，底部 [disclaimerUrl] 指向当前 KUNO 仓库的
/// `DISCLAIMER.md`，用户点击后通过 [showDisclaimerDialog] 在弹窗中查看摘要。
class UserAgreementPage extends StatefulWidget {
  static const String disclaimerUrl =
      'https://github.com/crazy-fri-1/KUNO/blob/main/DISCLAIMER.md';

  /// 同意后回调（首次启动时跳转到首页，已同意过则不展示）。
  final VoidCallback onAgreed;

  /// 是否为首次启动（决定"下一步"按钮文字与关闭行为）。
  final bool isFirstLaunch;

  /// 仅查看模式（设置 → 关于 中进入）：
  /// - 允许系统返回/物理返回关闭
  /// - 隐藏勾选与"下一步"按钮
  /// - 不写入已同意标记
  final bool isReview;

  const UserAgreementPage({
    super.key,
    required this.onAgreed,
    this.isFirstLaunch = true,
    this.isReview = false,
  });

  @override
  State<UserAgreementPage> createState() => _UserAgreementPageState();

  /// 弹出免责声明摘要；完整版链接统一指向 KUNO main 分支。
  static Future<void> showDisclaimerDialog(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('免责声明'),
        content: const SingleChildScrollView(
          child: Text(
            '感谢你关注 KUNO。在下载、安装或使用本软件之前，请仔细阅读以下条款。\n\n'
            '一、项目来源：KUNO 基于开源项目 MD3Music（原作者 zzyoxml，'
            'https://github.com/zzyoxml/md3Music）复刻并二次开发修改，并非完全从零原创。\n\n'
            '二、非官方性质：KUNO 不是酷狗音乐或酷狗概念版的官方软件，'
            '未获得酷狗及其母公司的官方授权、认可或赞助。\n\n'
            '三、内容与版权：播放链接、歌词、封面、歌单等均通过酷狗相关接口获取，'
            '版权归原作者所有。KUNO 不搭建公开音频曲库、不提供盗版下载源。\n\n'
            '四、隐私与数据：登录凭证和应用设置保存在本机；访问酷狗上游接口时，'
            '上游仍会接收账号、设备标识、IP 等请求信息。清除数据可能导致本地数据丢失。\n\n'
            '五、使用风险：第三方接口调用和账号登录可能触发验证码、限流或平台风控。'
            '软件按“原样”提供，开发者不保证接口持续可用，也不对账号异常、数据丢失或功能中断承担赔偿责任。\n\n'
            '六、许可边界：代码按 AGPL-3.0 开源；酷狗商标、接口商业使用权和音乐内容不在该开源授权范围内。'
            '严禁盗版分发、批量爬取和侵权用途。\n\n'
            '完整版请访问：\n${UserAgreementPage.disclaimerUrl}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Clipboard.setData(
                const ClipboardData(text: UserAgreementPage.disclaimerUrl),
              );
            },
            child: const Text('复制完整版链接'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }
}

class _UserAgreementPageState extends State<UserAgreementPage>
    with CarModePanelSuppressor<UserAgreementPage> {
  // 默认勾选：协议页只在首启/复看时出现，默认勾上省去一次手动点击。
  bool _agreed = true;

  /// SharedPreferences key：标记用户已同意协议。
  /// 条款更新到 KUNO 版后升为 v2，使老用户升级后重新确认一次。
  static const String _kAcceptedKey = 'user_agreement_accepted_v2';

  @override
  void initState() {
    super.initState();
    // 本页不显示车机模式常驻播放器面板
    suppressCarModePanel();
  }

  @override
  void dispose() {
    releaseCarModePanel();
    super.dispose();
  }

  Future<void> _onAgree() async {
    // 按下确认即视为同意：TV 遥控器在勾选框上按 OK 会取消勾选，
    // 若因此禁用按钮，焦点就再也落不到「下一步」（禁用按钮不可聚焦）。
    if (!_agreed) setState(() => _agreed = true);
    // 持久化同意标记
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kAcceptedKey, true);
    } catch (_) {}
    if (!mounted) return;
    // 覆盖「协议待确认但引导早已完成」的老用户；新用户在这里仍会被
    // requestPermissions 内部闸门拦住，直到引导页完成才弹授权窗。
    // ignore: discarded_futures
    requestPermissions();
    widget.onAgreed();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    // 仅查看模式有顶栏：毛玻璃形态（与液态玻璃互斥，共用底栏开关）下换透明
    // 栏体 + 模糊背景层，正文整体让出顶栏高度。
    final bool frost = widget.isReview &&
        !glassAppBarFloats() &&
        frostAppBarFloats(context);
    final double topInset = frost ? glassTopContentInset(context) : 0;
    return PopScope(
      // review 模式 / 非首次启动：允许返回
      // 首次启动：禁止返回跳过
      canPop: widget.isReview || !widget.isFirstLaunch,
      child: Scaffold(
        extendBodyBehindAppBar: frost,
        appBar: widget.isReview
            ? (frost
                ? glassAppBar(context, title: const Text('用户协议'))
                : AppBar(title: const Text('用户协议')))
            : null,
        body: ContentWidth(
          maxWidth: AppLayout.readableMaxWidth,
          child: SafeArea(
          top: !frost,
          child: Padding(
          padding: EdgeInsets.only(top: topInset),
          child: Column(
            children: [
              if (!widget.isReview) ...[
                const SizedBox(height: 24),
                // 顶部图标 + 标题（仅首次启动展示）
                Icon(
                  Icons.shield_outlined,
                  size: 56,
                  color: colorScheme.primary,
                ),
                const SizedBox(height: 12),
                Text(
                  '用户协议',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '请在使用本应用前仔细阅读以下用户协议。',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
              ] else
                const SizedBox(height: 8),
              // 协议正文（可滚动）
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '用户协议',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),
                      _Clause(
                        index: '一、',
                        text:
                            '本应用 KUNO 基于开源项目 MD3Music（原作者 zzyoxml）复刻并二次开发修改，源代码按 AGPL-3.0 协议发布；KUNO 是非官方第三方客户端。',
                      ),
                      _Clause(
                        index: '二、',
                        text:
                            '本应用不是破解工具或官方客户端，未获得酷狗官方授权。相关会员权益、音质与内容可用性以酷狗平台实际返回和账号权益为准。',
                      ),
                      _Clause(
                        index: '三、',
                        text:
                            '音乐、歌词、封面、歌单等资源的版权归酷狗平台、唱片公司及原作者等权利人所有；本应用不搭建公开音频曲库、不提供盗版下载源。',
                      ),
                      _Clause(
                        index: '四、',
                        text:
                            '登录凭证与应用设置保存在本机。访问酷狗上游接口时，上游仍会接收账号、设备标识、IP 等必要请求信息；请妥善保护账号安全。',
                      ),
                      _Clause(
                        index: '五、',
                        text:
                            '第三方接口调用、设备注册或登录可能触发验证码、限流或平台风控。软件按“原样”提供，接口变动或政策调整可能导致功能随时失效。',
                      ),
                      _Clause(
                        index: '六、',
                        text:
                            '请勿将本应用用于批量爬取、盗版传播、商业倒卖或其他侵权违法用途；代码本身的许可权利按 AGPL-3.0 执行，酷狗商标、接口和音乐内容不在开源授权范围内。',
                      ),
                      _Clause(
                        index: '七、',
                        text:
                            '因账号异常、数据丢失、服务中断或不当使用造成的后果由使用者自行承担。若不同意本协议或不再需要本应用，请停止使用并卸载。',
                      ),
                      const SizedBox(height: 16),
                      // 底部超链接：免责声明
                      Center(
                        child: RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: colorScheme.onSurfaceVariant,
                                  ),
                            children: [
                              const TextSpan(text: '查看完整'),
                              TextSpan(
                                text: '免责声明',
                                style: TextStyle(
                                  color: colorScheme.primary,
                                  decoration: TextDecoration.underline,
                                  fontWeight: FontWeight.w600,
                                ),
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () =>
                                      UserAgreementPage.showDisclaimerDialog(
                                        context,
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
              // 底部勾选 + 下一步（review 模式不展示）
              if (!widget.isReview)
                Builder(
                  builder: (context) {
                    // 壁纸开启时透明，与正文区透明度一致（公开版偏好 8.6）
                    final useBackgroundImage =
                        context.watch<ThemeProvider>().useBackgroundImage;
                    return Container(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                      decoration: BoxDecoration(
                        color: useBackgroundImage
                            ? colorScheme.surface.withValues(alpha: 0.2)
                            : colorScheme.surface,
                        border: Border(
                          top: BorderSide(
                            color: colorScheme.outlineVariant,
                            width: 0.5,
                          ),
                        ),
                      ),
                      child: Column(
                        children: [
                          InkWell(
                            onTap: () => setState(() => _agreed = !_agreed),
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 8,
                              ),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: Checkbox(
                                      value: _agreed,
                                      onChanged: (v) =>
                                          setState(() => _agreed = v ?? false,
                                        ),
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '我已阅读并同意 用户协议',
                                    style:
                                        Theme.of(context,
                                      ).textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              // TV：主动作拿首焦点，避免首停点落在勾选框上
                              autofocus: kTvBuild,
                              // 始终可点：按下即自动勾选并同意协议
                              onPressed: _onAgree,
                              style: FilledButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14,
                                  ),
                              ),
                              child: const Text('下一步'),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
            ],
            ),
          ),
          ),
        ),
      ),
    );
  }
}

/// 协议条款子项：编号 + 段落文本。
class _Clause extends StatelessWidget {
  final String index;
  final String text;

  const _Clause({required this.index, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: RichText(
        text: TextSpan(
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            height: 1.6,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          children: [
            TextSpan(
              text: index,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            TextSpan(text: text),
          ],
        ),
      ),
    );
  }
}

/// 读取"用户协议"是否已被同意。
Future<bool> isUserAgreementAccepted() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_UserAgreementPageState._kAcceptedKey) ?? false;
  } catch (_) {
    return false;
  }
}
