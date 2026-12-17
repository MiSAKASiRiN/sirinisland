# SirinIsland

一个用 Swift、AppKit 和 SwiftUI 写的小型 macOS 菜单栏应用。把鼠标移到屏幕顶部的刘海上，支持触感反馈的触控板会轻震一次，面板随后展开。移入下方歌词区不会触发震动。底栏菜单中的图钉可以固定面板，菜单栏里的SirinIsland图标可以打开功能、隐藏面板或退出。

## 正在播放

播放器将曲目信息发布到 macOS 的「正在播放」后，SirinIsland会在刘海左侧常驻显示封面、曲名、艺人和专辑，在右侧显示实时频谱。横轴从左侧低频到右侧高频，按对数频率排列。收起时归并为 6 个频段，展开后显示 32 个频段。柱高表示对应频段的强度，所有频段共用自动缩放的峰值参考，切换响度不同的曲目后会重新适应。收起和展开时，超出宽度的曲名和艺人／专辑会各自向左循环滚动，两轮之间留有空白并在开头停留 1 秒。切歌时音乐卡片自动展开，展开到位后播放封面切换，默认停留 4 秒；鼠标进入后由悬停接管，移开时收起，固定后保持展开。悬停可查看播放进度，点击播放按钮可暂停或继续。播放与暂停切换时，刘海宽度带阻尼弹簧过渡，封面、曲名和频谱随之与待机图标交叉淡化。暂停时刘海恢复普通外观，仍可从「音乐」页查看曲目。播放器没有提供封面时显示音符。

识别到 Persona 3（含 Reload、Portable 和 FES）时，主歌词使用 [Fusion Pixel 12px](https://github.com/TakWolf/fusion-pixel-font/releases/tag/2026.11.10) 蓝色加粗点阵字。Persona 4（含 Golden）的主歌词使用右倾粗圆体，有逐词时间戳时从灰白色逐词扫亮为明黄色，仅有整行时间戳时整行亮黄。红蓝色影随歌词节奏轻微左右抖动，暂停或开启「减少动态效果」时保持静止。Persona 5 的主歌词使用红黑拼贴字。P3 和 P5 有逐词时间戳时，未唱到的部分保持灰色，唱到时分别亮起蓝色和红色。只有整行时间戳时整行使用主题色。三种效果都支持收起和展开显示，保留歌名、译文和注音的原字体。

应用内置 Fusion Pixel、M PLUS Rounded 1c、Patua One、Anton 和 Crete Round Italic，原生与 WebKit 共用这五个字体文件，无需额外安装。字体未收录的字符由系统补字。

## 设置与外观

右键点击收起或展开的灵动岛，可打开「设置…」或退出 SirinIsland。也可从菜单栏打开设置。在「通用」中打开「开机自启」后，SirinIsland 会在登录 macOS 时自动启动。如果需要批准，点击「打开登录项…」前往系统设置。

在「通用」打开「隐藏菜单栏图标」可收起菜单栏入口。若灵动岛本身也被隐藏，菜单栏入口会暂时恢复。

在「外观 → 静态图标」预览并选择待机时左侧的图标。除了默认标志，还可选 Codex 剩余额度、Mac 电量、自定义图标或隐藏。额度和电量使用与电池提醒相同的圆环。额度默认显示主要窗口，也可选择次要窗口。自定义支持系统符号或本地图片，应用保存缩略图，移动原图不会影响显示。

在「专注」可调整计时时长，在「暂存」可管理文件引用。在「音乐」可选择歌词渲染器，调整「收起时显示歌词」和「切歌时自动展开」，以及展开后的停留时间（1–30 秒）。「音乐 → 歌词过滤 → 管理规则…」可分别关闭默认启用的词曲署名、翻译来源和纯音乐提示过滤，也可添加自定义正则表达式。修改立即应用于当前歌词。设置会自动保存。「收起时显示歌词」默认关闭，也可从菜单栏快速切换。开启后，播放有同步歌词的歌曲时，本体下方会保留歌词。鼠标移到与歌词条同一高度时，歌词会收起，范围覆盖灵动岛所在屏幕的整个宽度。移出这条横带后歌词恢复。点击仍会落到下方窗口，悬停在顶部本体可展开完整面板。

在岛内功能菜单选择「终端」即可在岛中输入命令。终端在用户主目录启动登录 Shell，切页和收起后保留会话；输入 `exit` 后可点击「重新启动终端」。

在岛内功能菜单选择「Codex」可查看当前数据目录所对应账号的剩余额度、重置时间、可用重置次数和继续使用状态。默认数据目录为 `~/.codex`。可在「设置 → Codex」选择其他目录或恢复默认目录。应用每两分钟通过本机 Codex 客户端查询一次。每个额度窗口剩余达到 20% 或 5% 时，岛会在歌词位置显示一次提醒；直接降至 5% 以下时只显示较低档提醒。

曲目信息使用 Sirin AL Player 项目中的 MediaRemoteAdapter。实时频谱需要 macOS 14.2 或更新版本和系统音频录制权限。首次播放时请按 macOS 提示授权。若频谱持续没有信号，可在「系统设置 → 隐私与安全性 → 屏幕与系统音频录制」检查SirinIsland的授权，再通过菜单栏选择「重新连接音频频谱」。频谱只读取当前播放器及其匹配的音频辅助进程，音频样本在内存中计算后丢弃。

频谱颜色取自当前专辑封面，切歌时渐变约 0.65 秒。底栏使用 Sirin AL Player 同款 AMLL DOM 歌词引擎。当前句及上下相邻句在同一个视图中排版，由底栏裁切出可见区域。逐字遮罩、长音弹跳与辉光、换行弹簧以及长间隔的三点呼吸动画均由引擎驱动。原文与译文分别按各自宽度横向滚动。原文跟随演唱进度，译文按该句时长滚动，句尾短暂停留。没有译文的句子上下居中。歌名、艺人／专辑与歌词的滚动都采用贝塞尔缓启动和阻尼弹簧减速。底栏右侧的按钮在歌词和「专注 / 暂存 / 音乐」菜单之间切换。

应用优先读取 Sirin AL Player 的本机 LRCX 歌词缓存。缺少逐字时间戳时，应用会按当前曲目信息查询网易云音乐，并尝试从 AMLL TTML 歌词库取得对应歌曲的逐字时间轴。可用的逐行歌词会先显示；补充时间轴到达后，立即切换到当前播放位置。LRCLIB 提供同步歌词后备来源。

## 音量与屏幕亮度

按音量键、屏幕亮度键或使用控制中心调节时，歌词栏会淡入对应的图标、进度条和百分比，静音时显示「静音」。进度条通过阻尼弹簧跟随连续调节。最后一次调节约 2.2 秒后恢复当前歌词。有同步歌词但关闭了常驻歌词时，提示条只在调节期间出现。面板收起时，即使正在播放的歌曲没有歌词或歌词仍在加载，音量和亮度也只从原宽度的底边下拉提示条。鼠标移入本体仍可展开完整面板。

首次使用时，在「系统设置 → 隐私与安全性 → 辅助功能」允许 SirinIsland，或从 SirinIsland 的「设置… → 通用 → 系统提示」打开授权。授权后应用直接处理可调输出设备的音量键和 macOS 原生可调屏幕的亮度键，右上角不再重复显示键盘音量提示。隐藏或退出灵动岛后系统照常处理音量和亮度键。

## 通知与系统专注状态

开启辅助功能权限后，SirinIsland 会把新出现的系统通知横幅显示在歌词位置。应用图标、标题和可见的预览停留约 4.6 秒，随后恢复原来的内容。在提供专注模式切换横幅的系统上，SirinIsland 会通过相同的辅助功能权限读取横幅上显示的模式名称和开关状态，在同一位置提示约 3 秒。

## 电量提示

Mac 接入电源、开始充电或电量降到 20% 及以下时，歌词位置会短暂显示提示。新连接的蓝牙或 USB 外设会显示设备名、连接方式和可用电量；系统提供分部件电量的 AirPods 会分别显示左耳、右耳和充电盒。单个部件开始充电或进入低电量时只提示该部件。设备图标外的圆环按实际百分比顺时针填充，21% 及以上为绿色，11%–20% 为琥珀色，10% 及以下为红色。低电量提醒在回升到 23% 后重新启用。单条电量或连接提示停留约 2.2 秒。多条通知、电量或连接提示连续到达时，按收到顺序展示，通知横幅每条 2.4 秒，其他提示每条 1.7 秒。音量、亮度与专注状态可以立即覆盖，随后继续展示被打断的提示及队列，最终恢复歌词。面板收起时提示沿底边下拉。

## 专注

选择 5、25 或 45 分钟，按播放键开始。计时过程中可以暂停、继续或重置。运行中的倒计时按结束时间计算，睡眠和重新启动应用后都会重新核对时间。倒计时结束时，正在运行的应用会播放提示音。

## 文件暂存

把 Finder 中的文件或文件夹拖到刘海，等暂存架展开后松开。拖住暂存列表中的文件名或图标，可将原文件交给支持文件拖放的应用。也可以点复制按钮，在 Finder 的目标文件夹按 ⌘V 粘贴。放大镜会在 Finder 中定位文件，叉号会移除暂存记录。暂存架保存在本机，使用文件书签指向原件。

## 本机编译

本机编译建议使用 Xcode 27.1，与 GitHub CI 和发布工作流一致。生成的应用支持 macOS 13 或更高版本。脚本编译当前 Mac 架构的程序，默认使用 Sirin AL Player 的 Developer ID Application 证书签署框架和主程序。保持同一团队、证书类型和应用标识符，可让后续版本匹配同一项辅助功能授权。其他开发者可用 SIRIN_SIGNING_IDENTITY 指定自己的签名身份。

```sh
./build.sh
open "build/SirinIsland.app"
```

播放器适配器及其依赖随源码放在 Vendor 中。首次构建时 SwiftPM 会下载终端使用的 SwiftTerm；依赖版本记录在 TerminalSupport/Package.resolved。许可随应用打包在 Resources/Licenses。

也可给脚本传入输出目录。刘海屏根据系统提供的安全区域定位，没有刘海时使用主屏幕顶部中央。

歌词引擎的打包文件位于 WebLyrics/assets，普通构建直接使用这些文件。要从已安装依赖的 Sirin AL Player 源码重新生成，运行 `WebLyrics/rebuild.sh /path/to/applemusic-like-lyrics`。源码映射随项目提供，AMLL 和所用依赖的许可证位于 WebLyrics/licenses。

SirinIsland 在自己的 WebLyrics 构建中用 single-line-balancer.ts 替换桌面播放器的断行模块。长句随进度横向滚动；重新打包只读取传入的 AL Player 源码目录。

## 分发与自动更新

正式版支持 Apple Silicon 和 macOS 13 及以上。首次安装可从 [GitHub Releases](https://github.com/MiSAKASiRiN/sirinisland/releases/latest) 或七牛 CDN 下载 DMG，打开后将 SirinIsland 拖入「应用程序」，也可解压 ZIP 后安装。从 1.35（构建号 36）起，正式版默认每天通过七牛检查更新、后台下载，并在应用正常退出时安装。可从菜单栏立即检查，或在「设置 → 关于」关闭自动检查、自动安装。使用公开 GitHub 仓库分发时，该页还可切换更新来源。1.34 Beta 1 可直接检查更新，更早且未配置更新源的版本需要手动安装一次。

「设置 → 关于 → 接收 Beta 测试版」默认关闭。开启后可从所选来源获取新的测试版和正式版，点「检查更新…」可立即检查。关闭后只检查正式版，已安装的测试版会在下一次有更高构建号的正式版时升级。

### 配置七牛和 GitHub

1. 建立 Kodo 空间，将自有 HTTPS 加速域名绑定到该空间，在 DNS 配置七牛分配的 CNAME，并启用证书。应用需要匿名读取该域名下的文件；如果使用私有源站，请配置 CDN 回源鉴权，使终端用户可以直接访问。以下示例域名为 `https://updates.example.com`。
2. 在 CDN 缓存规则中将 `.xml` 设为 1 分钟、`.zip` 设为 365 天，规则优先于全局规则。DMG 可沿用 ZIP 缓存规则。保留旧版本的安装包。SDK 会按 bucket 自动发现区域。[七牛缓存配置](https://developer.qiniu.com/fusion/4944/cache-configuration)
3. 在 tag 所在 GitHub 仓库的 **Settings → Environments** 创建 `release`，填写下表。发布任务使用 GitHub 自动提供的 `GITHUB_TOKEN` 和工作流声明的 `contents: write` 权限。公开仓库的 GitHub 更新源支持匿名访问；私有仓库的 Release 供有权限的成员下载，应用使用七牛源。

| Environment Variables | 填写内容 |
|---|---|
| `UPDATE_CDN_ORIGIN` | 自有 CDN 的 HTTPS 根地址，例如 `https://updates.example.com`，不含子路径 |
| `QINIU_BUCKET` | 该域名回源的 Kodo 空间名 |
| `SPARKLE_PUBLIC_KEY` | Sparkle 的 Base64 Ed25519 公钥 |
| `APPLE_TEAM_ID` | Developer ID Application 证书的 10 位 Team ID。沿用项目现有签名时为 `FR76DCGA8Q` |
| `NOTARY_KEY_ID` | 使用 API Key 公证时填写团队 Key ID |
| `NOTARY_ISSUER_ID` | 使用 API Key 公证时填写同一团队的 Issuer ID |

| Environment Secrets | 填写内容 |
|---|---|
| `APPLE_CERTIFICATE_P12_BASE64` | Developer ID Application 证书及其私钥导出的 .p12，以 Base64 编码；macOS 可用 `base64 -i signing.p12 \| pbcopy` |
| `APPLE_CERTIFICATE_PASSWORD` | 导出 .p12 时设置的密码 |
| `NOTARY_APPLE_ID`、`NOTARY_APP_PASSWORD` | 使用 Apple 专用密码公证时，分别填写 Apple 账户和该账户的专用密码 |
| `NOTARY_API_KEY_P8` | 使用 API Key 公证时填写 .p8 原文，保留 BEGIN/END 行和换行，同时设置 Key ID 和 Issuer ID |
| `SPARKLE_PRIVATE_KEY` | 与公钥配对的 Sparkle 私钥，填写 `generate_keys -x` 导出的文本 |
| `QINIU_ACCESS_KEY`、`QINIU_SECRET_KEY` | 七牛发布账户的 AK、SK，需要查询对象、上传版本包、覆盖稳定清单和刷新该 CDN 域名 URL 的权限 |

在自己的 Mac 上用以下命令生成或取回专用于 SirinIsland 的 Sparkle 密钥。使用 -p 输出公钥，使用 -x 将私钥写入指定文件，可从文件填入 GitHub Secret。保管好该密钥，后续发行沿用同一对密钥。

```sh
sparkle="$(scripts/sparkle.sh)"
"$sparkle/bin/generate_keys" --account SirinIsland
"$sparkle/bin/generate_keys" --account SirinIsland -p
(umask 077; "$sparkle/bin/generate_keys" --account SirinIsland -x "$HOME/SirinIsland-Sparkle.key")
```

### 打 tag 发布

提交发布用的 `Info.plist`。正式版 tag 为 `v<版本>`，测试版为 `v<版本>-beta.N`，其中 N 是从 1 开始的正整数。两者的数字版本部分都要与 `CFBundleShortVersionString` 相同。两个渠道共用严格递增的整数 `CFBundleVersion`，例如：

| tag | 应用版本 | 示例构建号 | GitHub Release |
|---|---|---:|---|
| `v1.35-beta.1` | 1.35 | 36 | Pre-release |
| `v1.35-beta.2` | 1.35 | 37 | Pre-release |
| `v1.35` | 1.35 | 38 | Latest |

在对应提交上创建并推送 tag，例如 `git tag v1.35-beta.1` 和 `git push origin v1.35-beta.1`。Actions 中的 **Publish update** 对两个渠道都使用同一个 `release` 环境，构建、公证、签署更新清单并核对两端 ZIP 和 DMG 的 SHA-256。DMG 使用已装订公证票据的应用制作，并单独签名、公证和装订。Sparkle 只使用 ZIP。Beta 发布只推进测试订阅清单。正式版会同时推进稳定和测试订阅清单。

| 用途 | 地址 |
|---|---|
| 应用默认检查 | `https://updates.example.com/sirinisland/stable/appcast.xml` |
| 七牛首次安装包（示例） | `https://updates.example.com/sirinisland/releases/v1.35/SirinIsland-1.35-arm64.dmg` |
| GitHub 备用源 | `https://github.com/<owner>/<repo>/releases/latest/download/appcast.xml` |
| 七牛测试订阅 | `https://updates.example.com/sirinisland/beta/appcast.xml` |
| GitHub 测试订阅 | `https://raw.githubusercontent.com/<owner>/<repo>/sparkle-updates/beta.xml` |

GitHub 测试订阅的 ZIP 仍从对应 Release 下载。工作流用现有的 `contents: write` 权限创建并维护 `sparkle-updates` 分支上的签名清单，以便在 GitHub Latest 指向正式版时也能发现测试版。如果仓库使用分支规则，请允许该工作流更新这个分支。

发布中断后可以在 Actions 重跑该次任务。同一 tag 会复用已暂存的公证 ZIP 和 DMG，Kodo 只接受相同内容的同名版本包，稳定清单会拒绝构建号倒退。若在 GitHub 已公开后七牛刷新失败，重跑会继续完成 CDN 发布。

本机构建默认不启动自动更新。在「设置 → 关于」中点击「检查更新…」可手动查询 GitHub 最新稳定版，查看结果后可自行前往发布页。配置了 Sparkle 的版本通过同一按钮检查所选来源和更新通道。要测试已配置的更新器，可给 `./build.sh` 同时传入环境变量 `UPDATE_CDN_ORIGIN`、`SPARKLE_PUBLIC_KEY` 和 `GITHUB_UPDATE_REPOSITORY=owner/repo`。开发构建只需要公钥。首次发布后可用两次递增构建在测试 Mac 上验证安装、退出和重启。

## 许可证

SirinIsland 的自有源码按 [Mozilla Public License Version 2.0（MPL-2.0）](LICENSE) 分发。第三方组件分别适用其随附的许可证。发行包中的 `SirinIsland.app/Contents/Resources/Licenses/` 包含许可证和项目源码地址。
