# 开发工具箱 · HarmonyOS

一个纯本地的 HarmonyOS NEXT 工具箱应用：查看网络环境、测下行速度（含推算宽带带宽）、Ping（TCP 延迟）、扫端口、调试 HTTP 接口。无后端、无账号、不采集任何数据。

> **项目状态**：代码已通过命令行全量构建（0 error），部分功能在真机上跑过（测速曾报失败，根因已定位并修复，见下），但**尚未做过完整的真机回归**，也**从未执行过单元测试**。
>
> 修复记录：测速原先用 `request()`（缓冲式）+ `dataReceiveProgress`，而该进度事件只对**流式响应**生效，导致累计字节恒为 0、界面误报「测速源不可用」。现已改为 `requestInStream()` + `dataReceive` 按分片累加，并把失败原因拆成「网络异常 / HTTP 状态码 / 源无数据」三种分别显示。**新的流式路径尚未在真机上验证。**

## 页面结构

底部三个页签：

| 页签 | 内容 |
|---|---|
| **首页** | 网络环境（IPv4 / IPv6 / 掩码 / 网关 / DNS / Wi-Fi 名称与速率 / 公网出口 IP）+ 下行测速（下载速度 / 推算带宽 / 曲线） |
| **工具箱** | 工具聚合入口：Ping、端口扫描、API 接口调试 |
| **我的** | 关于：版本、包名、开源地址、免责声明、Ping 的真实测法说明 |

工具箱内部用 `Navigation` + `NavPathStack` 做页面栈，工具页是 `NavDestination` 而非独立页面文件，所以 `main_pages.json` 里仍然只有 `pages/Index`。

## 功能

### 首页 · 网络环境

| 分组（自上而下） | 信息 | 来源 |
|---|---|---|
| **Wi-Fi**（置顶，仅 Wi-Fi 时出现） | 名称 / 速率 | `wifiManager.getLinkedInfo` |
| **本机网络**（一组） | IPv4 / IPv6 / 子网掩码 / 网关 / DNS | `getConnectionProperties` 的 `linkAddresses` + `prefixLength`、`routes`（筛 `isDefaultRoute`，优先 IPv4 默认路由再回退 IPv6）、`dnses` |
| **出口** | 公网出口 IP + 归属地 | 按顺序尝试多个公共接口，首个成功即用 |

不显示连接类型、网卡名、MTU 与 Wi-Fi 信号强度。

空值不再统一显示 `—`：网络确实没有 IPv6 时显示「未分配（当前网络无 IPv6）」，系统没上报网关 / DNS 时显示「系统未上报」。网关取值按「IPv4 默认路由 → IPv6 默认路由 → 任意非空网关」三级回退，不依赖 `RouteInfo.hasGateway`（该字段对默认路由并不总是置真）。

首页底部还有一个可折叠的**诊断信息**：展开后是系统上报的原始 `linkAddresses` / `routes` / `dnses`（含 `hasGateway`、`prefixLength`、`netId`），可长按复制，用来判断字段为空到底是系统没上报还是解析有误。

无网络时整页降级，不会渲染出一排空值卡片；公网 IP 查询失败只影响该卡片，并区分「查询中…」与「获取失败」。

### 首页 · 下行测速

- 用 `requestInStream()` 从测速源流式下载，`dataReceive` 按分片累加字节。
- **计时起点是第一个分片到达**，不含 TCP/TLS 建连。
- 每 200 ms 采样，实时速度曲线按当前峰值归一化重绘。
- 大号数字同时给出两种单位：**Mbps**（宽带口径）与 **MB/s**（下载口径）。
- 结束后给出：**下载速度**（MB/s）、**推算带宽**、平均 / 峰值 / 总量。
- **推算带宽**：把实测平均速度折算成常见宽带档位（10/20/50/100/200/300/500/1000/2000M）。判定规则是「实测达到档位的 80% 即归入该档」，取满足条件的最大档位。这只是估算，**不等于运营商签约带宽**——测速源限速、Wi-Fi 干扰、其他设备占用都会让结果偏低。
- 最长 15 s，可随时停止（停止后给出已测到的部分结果）。
- **测速源可在页面上编辑**，默认值写在 `common/Constants.ets` 的 `SPEED_TEST_URL`，改完用 preferences 记住。
- 默认源取 **100 MB**：高带宽（≥500M）下 50 MB 会在 1 秒内下完，样本太短会让 TCP 慢启动占比过高、结果偏低。

### 工具箱 · Ping

- 对「目标:端口」连续做 TCP 握手，输出最快 / 平均 / 最慢 / 成功次数。
- 默认端口 80、默认 4 次、上限 10 次。
- 界面主标题是「Ping」，下方明确标注**实测为 TCP 握手延迟，非 ICMP**。

> **为什么没有真正的 ICMP ping**：HarmonyOS 的 `@ohos.net.socket` 只提供 UDP / TCP / TLS / Multicast / Local 五种 socket，没有 raw socket，第三方应用也不能执行系统 `ping` 命令。因此本应用用 TCP 握手延迟替代——它衡量的是「到某个端口的往返时间」，不能等同于「主机是否存活」。

### 工具箱 · 端口扫描

- TCP connect 探测，固定 16 个 worker 的并发池从共享队列取端口，单次超时 500 ms。
- 预设端口组（Web / 远程 / 数据库 / 常用）+ 自定义表达式（如 `1-1024,3306,8080`）。
- 目标可以是 IP 或域名（域名先解析并显示解析结果）。
- 记住上次输入的目标与端口表达式。

### 工具箱 · API 接口调试

- 方法：GET / POST / PUT / DELETE / HEAD / OPTIONS（**没有 PATCH**——`http.RequestMethod` 枚举里不存在）。
- 请求头按行填写 `Key: Value`；请求体仅 POST / PUT 生效。
- 结果展示状态码、耗时、响应体原文（可复制）。
- 超时 15 s，不使用缓存。
- **不做**：请求历史、JSON 高亮折叠、Cookie 管理、忽略证书校验。

## 技术栈

- HarmonyOS NEXT / ArkTS / ArkUI **声明式 + 状态管理 V2**（`@ComponentV2` / `@Local` / `@Param`）
- `compatibleSdkVersion` 6.1.1(24) / `targetSdkVersion` 26.0.1 / `deviceTypes: ["phone"]`
- 零第三方运行时依赖；开发期仅有 `@ohos/hypium`、`@ohos/hamock`

## 项目结构

```
entry/src/main/ets/
├── pages/
│   ├── Index.ets              三页签外壳（唯一登记在 main_pages.json 的页面）
│   ├── home/                  首页功能
│   │   ├── HomeView.ets       容器 = NetworkInfoView + SpeedTestView（整页统一滚动）
│   │   ├── NetworkInfoView.ets 网络环境卡片
│   │   └── SpeedTestView.ets  测速
│   ├── toolbox/               工具箱功能
│   │   ├── ToolboxView.ets    工具列表 + Navigation 页面栈
│   │   ├── PingView.ets       Ping（TCP 握手延迟）
│   │   ├── PortScanView.ets   端口扫描
│   │   └── ApiDebugView.ets   API 接口调试
│   └── mine/
│       └── MineView.ets       关于
├── features/                  纯逻辑，不 import 任何 UI
│   ├── NetworkInfoService.ets
│   ├── SpeedTestService.ets   requestInStream 流式测速
│   ├── PortScanService.ets    probe / 并发池 / measureDelay（Ping 复用）
│   └── ApiDebugService.ets    HTTP 请求执行 + 请求头解析
├── model/NetworkModels.ets    全部类型定义，零 import
└── common/                    Constants / IpUtils / SpeedMath / PrefsStore
```

依赖方向单向：`pages → features → model`，横向共用 `common`；同一功能目录内（如 `pages/home/`）才允许容器组合子组件；`features` 从不引用 UI。`model` 与 `IpUtils` 保持零依赖，因而能被本地单元测试直接引用。

> 说明：`pages/` 下只有 `Index.ets` 是真正的「页面」（带 `@Entry` 且登记在 `main_pages.json`），`home/` `toolbox/` `mine/` 里的是按功能归类的 UI 组件。工具页本身是 `NavDestination`，同样不登记为页面。

## 构建与运行

需要 **DevEco Studio 26.0** 及以上。

1. DevEco Studio 打开工程根目录。
2. `File > Project Structure > Signing Configs` 勾选 **Automatically generate signature**（本仓库**不包含**签名材料，`.sign/` 已加入 `.gitignore`）。
3. 连接真机或启动模拟器，`Run 'entry'`。

命令行构建（工程内未包含 `hvigorw` wrapper，需用 DevEco 自带的那份）：

```bash
# 先设置 NODE_HOME / DEVECO_SDK_HOME 指向本机 DevEco 的 tools/node 与 sdk
<DevEco>/tools/hvigor/bin/hvigorw --mode module -p product=default -p buildMode=debug assembleHap --no-daemon
```

产物在 `entry/build/default/outputs/default/`。

## 权限

只有三个，全部是 `system_grant`（安装即授予，无运行时弹窗）：

| 权限 | 用途 |
|---|---|
| `ohos.permission.INTERNET` | 测速下载、TCP 连接探测、公网 IP 查询、API 调试 |
| `ohos.permission.GET_NETWORK_INFO` | 读取 IP / 网关 / DNS / MTU 等网络配置 |
| `ohos.permission.GET_WIFI_INFO` | 读取当前 Wi-Fi 名称与信号 |

不申请 `GET_WIFI_PEERS_MAC`，因此**不显示 BSSID**；MAC 地址也不会展示。

## 已知限制

- Ping 不是 ICMP（见上），且**必须指定端口**——无法像系统 ping 那样只给主机名。
- 只做**下行**测速：`@ohos.net.http` 没有上传进度事件，做精准上行测速需要自建接收端。
- API 调试不支持 PATCH；不带历史记录。
- 测速源是第三方地址，可达性取决于你的网络；不通时在页面上换一个你自己的大文件地址即可。
- 应用名与各页文案目前是硬编码中文，尚未走资源文件（多语言需再改造）。
- 无端口扫描历史记录，只记住上次输入。

## 测试

`entry/src/test` 下有 `IpUtils` 与 `SpeedMath` 的 hypium 用例（纯函数，共 37 条断言），但：

- **尚未执行过**（无设备、无测试运行器）；
- `entry/src/test` **不参与** `assembleHap` 编译，其语法/类型未被构建覆盖。

在 DevEco Studio 中右键测试文件即可运行。

## 免责声明

Ping 与端口扫描功能仅供**扫描你拥有或已获授权**的网络与设备。在未授权的情况下扫描他人主机可能违法，也可能违反服务条款。此外，含端口扫描功能的 App 上架应用商店大概率被拒，本项目按**个人自用**定位。

## 许可证

未选择开源许可证。默认情况下保留所有权利；如需他人使用，请补充 `LICENSE`。

## 文档

开发过程中的文档只保留在本地 `docs/` 目录，**已在 `.gitignore` 中排除，不随本仓库分发**：

- `docs/交付说明-开发工具箱.md` — 已验证 / 未验证边界、真机复验清单、已知欠账
- `docs/项目结构.md` — 目录、依赖方向、调用链、状态归属
- `docs/superpowers/specs/` — 设计文档
- `docs/superpowers/plans/` — 实施计划
