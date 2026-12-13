# 网络工具箱 · HarmonyOS

一个纯本地的 HarmonyOS NEXT 网络工具应用：查看当前网络环境、测下行速度、测 TCP 延迟与扫端口。无后端、无账号、不采集任何数据。

> **项目状态**：代码已通过命令行全量构建（0 error），但**尚未在真机或模拟器上运行过**，也**从未执行过单元测试**。UI 表现、刷新行为、以及三个外部网络依赖（测速源、公网 IP 接口、`dataReceiveProgress` 回调）都还没有运行期证据。详见 [交付说明](docs/交付说明-网络工具箱.md)。

## 功能

### 1. 网络环境

| 信息 | 来源 |
|---|---|
| 连接类型（Wi-Fi / 蜂窝 / 以太网 / VPN） | `connection.getNetCapabilities` 的 `bearerTypes` |
| 网卡名、IPv4、IPv6、子网掩码 | `connection.getConnectionProperties` 的 `linkAddresses` + `prefixLength` |
| 网关 | `routes` 中筛 `isDefaultRoute`，优先 IPv4 默认路由，回退 IPv6 |
| DNS、MTU | `dnses`、`mtu` |
| Wi-Fi 名称 / 信号 / 速率 | `wifiManager.getLinkedInfo`（仅 Wi-Fi 时显示，其它网络隐藏该卡片） |
| 公网出口 IP + 归属地 | 按顺序尝试多个公共接口，首个成功即用 |

无网络时**整页降级**，不会渲染出一排空值卡片。公网 IP 查询失败只影响该卡片，并区分「查询中…」与「获取失败」。

### 2. 下行测速

- 从内置测速源下载固定大小文件，用 `dataReceiveProgress` 累计已收字节。
- **计时起点是第一个字节到达**，不含 TCP/TLS 建连时间。
- 每 200 ms 采样一次，实时速度曲线按当前峰值归一化重绘；结束后给出平均速度、峰值与总下载量。
- 最长 15 s，可随时停止（停止后仍会给出已测到的部分结果）。

### 3. TCP 延迟与端口扫描

- **端口扫描**：TCP connect 探测，固定 16 个 worker 的并发池从共享队列取端口，单次超时 500 ms。支持预设端口组（Web / 远程 / 数据库 / 常用）与自定义表达式（如 `1-1024,3306,8080`）。
- **TCP 延迟**：对同一目标端口连续握手 4 次，给出 min / avg / max 与丢失次数。
- 目标可以是 IP 或域名（域名会先解析并显示解析结果）。

> ⚠️ **没有 ICMP ping**：HarmonyOS 的 `@ohos.net.socket` 只提供 UDP / TCP / TLS / Multicast / Local 五种 socket，没有 raw socket，第三方应用无法发送 ICMP，也不能执行系统命令。因此本项目用 **TCP 握手延迟**替代 ICMP ping —— 它测的是「到某个端口的往返时间」，不是「主机是否存活」。界面上也一律写「TCP 延迟」。

## 技术栈

- HarmonyOS NEXT / ArkTS / ArkUI **声明式 + 状态管理 V2**（`@ComponentV2` / `@Local` / `@Param` / `@Monitor`）
- `compatibleSdkVersion` 6.1.1(24) / `targetSdkVersion` 26.0.1 / `deviceTypes: ["phone"]`
- 零第三方运行时依赖；开发期仅有 `@ohos/hypium`、`@ohos/hamock`

## 项目结构

```
entry/src/main/ets/
├── pages/Index.ets            Tabs 壳；唯一读 preferences 的地方
├── view/                      三个面板（只做渲染与状态机）
│   ├── NetworkInfoView.ets
│   ├── SpeedTestView.ets
│   └── PortScanView.ets
├── features/                  三个服务（纯逻辑，不 import 任何 UI）
│   ├── NetworkInfoService.ets
│   ├── SpeedTestService.ets
│   └── PortScanService.ets
├── model/NetworkModels.ets    全部类型定义，零 import
└── common/                    Constants / IpUtils / SpeedMath / PrefsStore
```

依赖方向是单向的：`pages → view → features → model`，横向共用 `common`；`view` 之间互不引用，`features` 从不引用 UI。`model` 与 `IpUtils` 保持零依赖，因而能被本地单元测试直接引用。

更详细的目录与依赖说明见 [项目结构](docs/项目结构.md)。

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
| `ohos.permission.INTERNET` | 测速下载、TCP 连接探测、公网 IP 查询 |
| `ohos.permission.GET_NETWORK_INFO` | 读取 IP / 网关 / DNS / MTU 等网络配置 |
| `ohos.permission.GET_WIFI_INFO` | 读取当前 Wi-Fi 名称与信号 |

不申请 `GET_WIFI_PEERS_MAC`，因此**不显示 BSSID**；MAC 地址也不会展示。

## 已知限制

- 只做**下行**测速：`@ohos.net.http` 没有上传进度事件，做精准上行测速需要自建接收端。
- 不保存历史记录：只用 `preferences` 记住上次输入的扫描目标与端口。
- 三个外部地址写死在 `common/Constants.ets` 的 `SPEED_TEST_URL` 与 `PUBLIC_IP_APIS` 中，不可达时改这一处即可。
- 应用名与面板文案目前是硬编码中文，尚未走资源文件（多语言需再改造）。
- 测速使用 `request()` + `ARRAY_BUFFER`，约 50 MB 响应体会全量缓冲在内存里；流式方案（`requestInStream`）尚未采用。

## 测试

`entry/src/test` 下有 `IpUtils` 与 `SpeedMath` 的 hypium 用例（纯函数，共 37 条断言），但：

- **尚未执行过**（本机无设备、无测试运行器）；
- `entry/src/test` **不参与** `assembleHap` 编译，其语法/类型未被构建覆盖。

在 DevEco Studio 中右键测试文件即可运行。

## 免责声明

端口扫描功能仅供**扫描你拥有或已获授权**的网络与设备。在未授权的情况下扫描他人主机可能违法，也可能违反服务条款。此外，含端口扫描功能的 App 上架应用商店大概率被拒，本项目按**个人自用**定位。

## 许可证

未选择开源许可证。默认情况下保留所有权利；如需他人使用，请补充 `LICENSE`。

## 文档

- [交付说明](docs/交付说明-网络工具箱.md) — 已验证 / 未验证边界、真机复验清单、已知欠账
- [项目结构](docs/项目结构.md) — 目录、依赖方向、三条调用链、状态归属
- [设计文档](docs/superpowers/specs/2026-12-13-harmony-net-tools-design.md) — 能力核实结论、数据模型、实现方案、风险
- [实施计划](docs/superpowers/plans/2026-12-13-harmony-net-tools.md) — 分任务的实现步骤与验收点
