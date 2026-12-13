import { common } from '@kit.AbilityKit';
import { PortScanService } from '../../features/PortScanService';
import { parsePortExpr } from '../../common/IpUtils';
import { ScanResult, PortState, PortGroup } from '../../model/NetworkModels';
import { PORT_GROUPS } from '../../common/Constants';
import { PrefsStore } from '../../common/PrefsStore';

@ComponentV2
export struct PortScanView {
  @Local target: string = '';
  @Local portsExpr: string = '22,80,443,8080';
  /** 扫描状态机的唯一权威位：true 时按钮只能走 cancel()，不得再调 scan()。 */
  @Local scanning: boolean = false;
  @Local done: number = 0;
  @Local total: number = 0;
  @Local resolvedIp: string = '';
  /** 输入/解析失败的提示。与正常的进度、结果文案分开，避免配色混淆。 */
  @Local clue: string = '';
  /** 只装 OPEN 端口的结果，按到达顺序追加。 */
  @Local results: Array<ScanResult> = [];
  /** 一轮扫描收尾后的结论（完成 / 中途停止），不参与异常提示。 */
  @Local resultText: string = '';
  private service: PortScanService = new PortScanService();
  /** startScan 的解析窗口内是否被点了「停止」：用于拦下尚未发起的探测。 */
  private stopRequested: boolean = false;
  /** 用户是否已经自己编辑过输入：为真时不再用持久化的值覆盖。 */
  private edited: boolean = false;

  aboutToAppear(): void {
    this.loadLastInput();
  }

  /**
   * 读上次输入并播种。
   * 页面重构后本组件是 preferences 的唯一读/写方（父组件不再下发 @Param），
   * 读到值就补进输入框；用户已经开始输入则完全不动，避免覆盖正在打字的内容。
   * 读盘失败保持默认值即可，不报错、不留未处理的 Promise 拒绝。
   */
  private loadLastInput(): void {
    const ctx = this.getUIContext().getHostContext() as common.Context;
    if (ctx === undefined || ctx === null) {
      return;
    }
    PrefsStore.loadTarget(ctx).then((v: string) => {
      if (!this.edited && v.length > 0) {
        this.target = v;
      }
    }).catch(() => {});
    PrefsStore.loadPorts(ctx).then((v: string) => {
      if (this.edited) {
        return;
      }
      const groupExpr: string = this.portsOf(v);
      if (groupExpr.length > 0) {
        this.portsExpr = groupExpr;
      } else if (parsePortExpr(v).length > 0) {
        this.portsExpr = v;
      }
    }).catch(() => {});
  }

  private portsOf(name: string): string {
    for (const g of PORT_GROUPS) {
      if (g.name === name) {
        return g.ports.join(',');
      }
    }
    return '';
  }

  private async startScan(): Promise<void> {
    this.stopRequested = false;
    const targetText: string = this.target.trim();
    if (targetText.length === 0) {
      this.clue = '请输入目标 IP 或域名';
      return;
    }
    const ports: Array<number> = parsePortExpr(this.portsExpr);
    if (ports.length === 0) {
      this.clue = '端口表达式无效（示例：22,80,443,8000-8100）';
      return;
    }

    this.clue = '';
    this.resultText = '';
    this.resolvedIp = '';
    this.results = [];
    this.done = 0;
    // total 在解析成功后才赋值：解析失败时进度条不出现，不留「0/0」的空壳
    this.total = 0;
    this.scanning = true;
    try {
      const ip: string = await PortScanService.resolveHost(targetText);
      if (ip.length === 0) {
        this.clue = `目标解析失败：${targetText}`;
        return;
      }
      // 解析期间用户点了停止：scan() 尚未发起，而它的开场会复位 cancelled，
      // 直接放行会让「停止」被静默吞掉。这里拦下，本轮不发起任何探测。
      // 放在 resolvedIp/total 赋值之前：不留下 0/N 的空进度条，与解析失败路径同形。
      if (this.stopRequested) {
        this.clue = '已停止：处于目标解析阶段，未发起端口探测';
        return;
      }

      // 记住本次输入：本组件是 preferences 的唯一写入方，Index 只读不写，
      // 数据流保持单向（Index → @Param → 本组件 → 写盘）。
      // fire-and-forget：写盘失败不该影响本轮扫描，catch 兜住避免未处理的 Promise 拒绝。
      const ctx = this.getUIContext().getHostContext() as common.Context;
      if (ctx !== undefined && ctx !== null) {
        PrefsStore.saveTarget(ctx, this.target.trim()).catch(() => {});
        PrefsStore.savePorts(ctx, this.portsExpr).catch(() => {});
      }

      this.resolvedIp = ip;
      this.total = ports.length;

      // 回调里只做计数与追加：不调用任何可能抛异常的 API（scan() 不兜回调异常）
      await this.service.scan(ip, ports, (r: ScanResult) => {
        this.done = this.done + 1;
        if (r.state === PortState.OPEN) {
          const next: Array<ScanResult> = this.results.slice();
          next.push(r);
          this.results = next;
        }
      });

      // cancel() 之后 scan() 仍要等在途探测收尾（约 500ms）才 resolve，
      // 因此 done < total 且没有 clue，就是「用户中途停止」这一种情形。
      if (this.done === this.total) {
        this.resultText = `扫描完成：共 ${this.total} 个端口，开放 ${this.results.length} 个`;
      } else {
        this.resultText = `已停止：已探测 ${this.done}/${this.total} 个端口，开放 ${this.results.length} 个`;
      }
    } finally {
      // 唯一权威位的唯一复位点：正常结束、提前 return、异常都经过这里
      this.scanning = false;
    }
  }

  build() {
    Column() {
      Text('端口扫描')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .width('100%')
        .padding({ bottom: 8 })

      TextInput({ text: this.target, placeholder: '目标 IP 或域名' })
        .width('100%')
        .height(40)
        .enabled(!this.scanning)
        .onChange((v: string) => {
          this.edited = true;
          this.target = v;
        })

      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(PORT_GROUPS, (g: PortGroup) => {
          Text(g.name)
            .fontSize(13)
            .padding({ left: 10, right: 10, top: 4, bottom: 4 })
            .borderRadius(12)
            .backgroundColor($r('app.color.card_bg'))
            .margin({ right: 8, top: 8 })
            .onClick(() => {
              // 扫描中忽略点击：本轮的端口集合在 startScan 时已定，中途改输入只会误导进度
              if (!this.scanning) {
                this.portsExpr = this.portsOf(g.name);
              }
            })
        }, (g: PortGroup) => g.name)
      }
      .width('100%')

      TextInput({ text: this.portsExpr, placeholder: '端口表达式，如 1-1024,3306' })
        .width('100%')
        .height(40)
        .enabled(!this.scanning)
        .margin({ top: 8 })
        .onChange((v: string) => {
          this.edited = true;
          this.portsExpr = v;
        })

      Button(this.scanning ? '停止' : '开始扫描')
        .width('100%')
        .height(40)
        .margin({ top: 8 })
        .onClick(() => {
          if (this.scanning) {
            // 只置取消标志；scanning 保持 true 直到 scan() 的在途探测收尾，
            // 期间按钮仍是「停止」，用户不可能在这约 500ms 窗口里触发被静默丢弃的新 scan()
            // stopRequested 覆盖另一段窗口：resolveHost 尚未返回时 scan() 还没发起，
            // 只有这个标志能让 startScan 在解析返回后放弃本轮
            this.stopRequested = true;
            this.service.cancel();
          } else {
            this.startScan();
          }
        })

      if (this.total > 0) {
        Progress({ value: this.done, total: Math.max(1, this.total), type: ProgressType.Linear })
          .width('100%')
          .margin({ top: 8 })
        Text(`${this.done}/${this.total}`)
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'))
          .width('100%')
          .textAlign(TextAlign.End)
      }

      if (this.resolvedIp.length > 0) {
        Text(`目标 IP：${this.resolvedIp}`)
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'))
          .width('100%')
          .margin({ top: 4 })
      }
      if (this.resultText.length > 0) {
        Text(this.resultText)
          .fontSize(13)
          .fontColor($r('app.color.text_secondary'))
          .width('100%')
          .margin({ top: 4 })
      }
      if (this.clue.length > 0) {
        Text(this.clue)
          .fontSize(13)
          .fontColor($r('app.color.state_timeout'))
          .width('100%')
          .margin({ top: 4 })
      }

      List() {
        ForEach(this.results, (r: ScanResult) => {
          ListItem() {
            Row() {
              Text(`${r.port}`)
                .fontSize(15)
                .fontFamily('HarmonyOS Sans Mono')
                .width(80)
              Text('开放')
                .fontSize(13)
                .fontColor($r('app.color.state_open'))
                .layoutWeight(1)
              Text(`${r.rttMs} ms`)
                .fontSize(13)
                .fontFamily('HarmonyOS Sans Mono')
                .fontColor($r('app.color.text_secondary'))
            }
            .width('100%')
            .padding({ top: 10, bottom: 10 })
          }
        }, (r: ScanResult) => `${r.port}`)
      }
      .layoutWeight(1)
      .width('100%')
      .divider({ strokeWidth: 1, color: $r('app.color.card_bg') })
    }
    .width('100%')
    .height('100%')
    .padding(16)
  }
}
