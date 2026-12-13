import { common } from '@kit.AbilityKit';
import { SpeedTestService } from '../../features/SpeedTestService';
import { formatRate, formatBytes, formatMBps } from '../../common/IpUtils';
import { SpeedMath } from '../../common/SpeedMath';
import { SpeedSample, SpeedResult, SpeedOutcome } from '../../model/NetworkModels';
import { SPEED_DURATION_MS, SPEED_TEST_URL } from '../../common/Constants';
import { PrefsStore } from '../../common/PrefsStore';

/** 曲线画布尺寸（vp）。Polyline.points 的单位是 vp，不是百分比。 */
const CHART_WIDTH: number = 320;
const CHART_HEIGHT: number = 100;

@ComponentV2
export struct SpeedTestView {
  @Local running: boolean = false;
  /** 测速源，页面上可改；记住上次填的值。 */
  @Local urlText: string = SPEED_TEST_URL;
  @Local currentText: string = '0.00 Mbps';
  @Local curMBps: string = '0.00 MB/s';
  @Local downText: string = '—';
  @Local tierText: string = '—';
  @Local avgText: string = '—';
  @Local peakText: string = '—';
  @Local totalText: string = '—';
  @Local clue: string = '';
  @Local points: Array<Array<number>> = [];
  private service: SpeedTestService = new SpeedTestService();
  private maxSeen: number = 0;
  private lastBytes: number = 0;
  private lastMs: number = 0;
  /** 原始采样点：[elapsedMs, speedBps]。绘制坐标始终由整份原始数据按当前分母重算。 */
  private raw: Array<Array<number>> = [];

  aboutToAppear(): void {
    const ctx = this.getUIContext().getHostContext() as common.Context;
    if (ctx === undefined || ctx === null) {
      return;
    }
    PrefsStore.loadSpeedUrl(ctx).then((v: string) => {
      if (v.length > 0) {
        this.urlText = v;
      }
    }).catch(() => {});
  }

  private rebuildPoints(): void {
    const next: Array<Array<number>> = [];
    for (const item of this.raw) {
      const elapsed: number = item[0];
      const speed: number = item[1];
      // x 轴：整段测速时长映射到画布宽度（vp）
      const x: number = Math.min(CHART_WIDTH, elapsed / SPEED_DURATION_MS * CHART_WIDTH);
      // y 轴：0 在顶部，统一用当前 maxSeen 作分母，保证所有点口径一致
      const ratio: number = this.maxSeen > 0 ? speed / this.maxSeen * CHART_HEIGHT : 0;
      const y: number = Math.min(CHART_HEIGHT, Math.max(0, CHART_HEIGHT - ratio));
      next.push([x, y]);
    }
    this.points = next;
  }

  private onSample(s: SpeedSample): void {
    // 服务可能在 start() 落地后仍补派一次采样：此时画面已定格为最终结果，迟到样本直接丢弃
    if (!this.running) {
      return;
    }
    const dt: number = s.elapsedMs - this.lastMs;
    const db: number = s.bytes - this.lastBytes;
    this.lastBytes = s.bytes;
    this.lastMs = s.elapsedMs;
    if (dt <= 0 || db < 0) {
      return;
    }
    const speed: number = db * 1000 / dt;
    this.currentText = formatRate(speed);
    this.curMBps = formatMBps(speed);
    if (speed > this.maxSeen) {
      this.maxSeen = speed;
    }
    this.raw.push([s.elapsedMs, speed]);
    this.rebuildPoints();
  }

  private async start(): Promise<void> {
    const source: string = this.urlText.trim();
    // 记住测速源：写盘失败不影响本轮测速
    const ctx = this.getUIContext().getHostContext() as common.Context;
    if (ctx !== undefined && ctx !== null) {
      PrefsStore.saveSpeedUrl(ctx, source).catch(() => {});
    }
    this.running = true;
    this.clue = '';
    this.currentText = '0.00 Mbps';
    this.curMBps = '0.00 MB/s';
    this.downText = '—';
    this.tierText = '—';
    this.avgText = '—';
    this.peakText = '—';
    this.totalText = '—';
    this.points = [];
    this.raw = [];
    this.maxSeen = 0;
    this.lastBytes = 0;
    this.lastMs = 0;
    try {
      const outcome: SpeedOutcome = await this.service.start(source, (s: SpeedSample) => {
        this.onSample(s);
      });
      if (outcome.result === null) {
        // 失败原因由 service 区分（网络异常 / HTTP 状态码 / 源无数据），不再一律报「源不可用」
        this.clue = outcome.message.length > 0 ? `测速失败：${outcome.message}` : '测速失败';
        return;
      }
      const result: SpeedResult = outcome.result;
      this.currentText = formatRate(result.avgBps);
      this.curMBps = formatMBps(result.avgBps);
      this.downText = formatMBps(result.avgBps);
      this.tierText = SpeedMath.estimateBandwidth(result.avgBps);
      this.avgText = formatRate(result.avgBps);
      this.peakText = formatRate(result.peakBps);
      this.totalText = `${formatBytes(result.totalBytes)} / ${(result.durationMs / 1000).toFixed(1)} s`;
    } finally {
      // 无论成功、中断还是异常抛出，都必须解锁面板，否则按钮永远停在「停止」
      this.running = false;
    }
  }

  // 数值行一律用「不接收参数的 @Builder 成员方法」：@Builder 按值传参时参数变化不会刷新内部 UI。

  @Builder
  rowAvg() {
    Row() {
      Text('平均')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .width(80)
      Text(this.avgText)
        .fontSize(14)
        .fontFamily('HarmonyOS Sans Mono')
        .layoutWeight(1)
        .textAlign(TextAlign.End)
    }
    .width('100%')
    .padding({ top: 6, bottom: 6 })
  }

  @Builder
  rowPeak() {
    Row() {
      Text('峰值')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .width(80)
      Text(this.peakText)
        .fontSize(14)
        .fontFamily('HarmonyOS Sans Mono')
        .layoutWeight(1)
        .textAlign(TextAlign.End)
    }
    .width('100%')
    .padding({ top: 6, bottom: 6 })
  }

  @Builder
  rowTotal() {
    Row() {
      Text('总量')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .width(80)
      Text(this.totalText)
        .fontSize(14)
        .fontFamily('HarmonyOS Sans Mono')
        .layoutWeight(1)
        .textAlign(TextAlign.End)
    }
    .width('100%')
    .padding({ top: 6, bottom: 6 })
  }

  @Builder
  rowDown() {
    Row() {
      Text('下载速度')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .width(80)
      Text(this.downText)
        .fontSize(14)
        .fontFamily('HarmonyOS Sans Mono')
        .layoutWeight(1)
        .textAlign(TextAlign.End)
    }
    .width('100%')
    .padding({ top: 6, bottom: 6 })
  }

  @Builder
  rowTier() {
    Row() {
      Text('推算带宽')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .width(80)
      Text(this.tierText)
        .fontSize(14)
        .fontFamily('HarmonyOS Sans Mono')
        .layoutWeight(1)
        .textAlign(TextAlign.End)
    }
    .width('100%')
    .padding({ top: 6, bottom: 6 })
  }

  build() {
    Column() {
      Text('测速')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .width('100%')
        .padding({ bottom: 8 })

      Text('从下面的地址流式下载，测试下行带宽。地址不通可以换成你自己的大文件地址。')
        .fontSize(12)
        .fontColor($r('app.color.text_secondary'))
        .width('100%')
        .padding({ bottom: 8 })

      TextInput({ text: this.urlText, placeholder: '测速源 URL' })
        .width('100%')
        .height(40)
        .enabled(!this.running)
        .onChange((v: string) => {
          this.urlText = v;
        })

      Text(this.currentText)
        .fontSize(40)
        .fontWeight(FontWeight.Bold)
        .fontFamily('HarmonyOS Sans Mono')
        .margin({ top: 12 })

      Text(this.curMBps)
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .fontFamily('HarmonyOS Sans Mono')

      Polyline({ width: CHART_WIDTH, height: CHART_HEIGHT })
        .points(this.points)
        .strokeWidth(2)
        .stroke($r('app.color.state_open'))
        .fillOpacity(0)
        .backgroundColor($r('app.color.card_bg'))
        .borderRadius(12)
        .margin({ top: 8, bottom: 8 })

      Column() {
        this.rowDown()
        this.rowTier()
        this.rowAvg()
        this.rowPeak()
        this.rowTotal()
      }
      .width('100%')
      .padding({ left: 12, right: 12 })

      Text('「推算带宽」按实测平均速度折算成常见宽带档位（实测达到档位 80% 即归入该档），不是运营商签约带宽；' +
        '测速源限速、Wi-Fi 干扰、同时占用都会让结果偏低。')
        .fontSize(11)
        .fontColor($r('app.color.text_secondary'))
        .width('100%')
        .padding({ left: 12, right: 12, top: 6 })

      if (this.clue.length > 0) {
        Text(this.clue)
          .fontSize(13)
          .fontColor($r('app.color.state_timeout'))
          .width('100%')
          .margin({ top: 8 })
      }

      Button(this.running ? '停止' : '开始测速')
        .width('100%')
        .height(44)
        .margin({ top: 16 })
        .onClick(() => {
          if (this.running) {
            this.service.stop();
          } else {
            this.start();
          }
        })
    }
    .width('100%')
    .padding(16)
  }
}
