import { PortScanService } from '../../features/PortScanService';
import { DelaySummary } from '../../model/NetworkModels';
import { PING_DEFAULT_PORT, PING_DEFAULT_ROUNDS, PING_MAX_ROUNDS } from '../../common/Constants';

/**
 * Ping（TCP 握手延迟）。
 *
 * HarmonyOS 第三方应用没有 raw socket、也不能执行系统命令，发不了 ICMP。
 * 因此这里对「目标:端口」连续做 TCP 握手，统计往返时间——测的是端口连通与往返耗时，
 * 不是主机存活。界面上用「Ping」作主标题，并在下方标注真实测法，不写 ICMP 作为能力宣称。
 */
@ComponentV2
export struct PingView {
  @Local target: string = '';
  @Local portText: string = `${PING_DEFAULT_PORT}`;
  @Local roundsText: string = `${PING_DEFAULT_ROUNDS}`;
  @Local measuring: boolean = false;
  @Local clue: string = '';
  @Local targetIp: string = '';
  @Local hasSample: boolean = false;
  @Local minText: string = '—';
  @Local avgText: string = '—';
  @Local maxText: string = '—';
  @Local okText: string = '—';

  private async measure(): Promise<void> {
    if (this.measuring) {
      return;
    }
    const host: string = this.target.trim();
    if (host.length === 0) {
      this.clue = '请输入目标 IP 或域名';
      return;
    }
    const port: number = Number(this.portText.trim());
    if (!Number.isInteger(port) || port < 1 || port > 65535) {
      this.clue = '端口需为 1-65535 的整数';
      return;
    }
    let rounds: number = Number(this.roundsText.trim());
    if (!Number.isInteger(rounds) || rounds < 1) {
      this.clue = `次数需为 1-${PING_MAX_ROUNDS} 的整数`;
      return;
    }
    if (rounds > PING_MAX_ROUNDS) {
      rounds = PING_MAX_ROUNDS;
    }

    this.clue = '';
    this.targetIp = '';
    this.hasSample = false;
    this.minText = '—';
    this.avgText = '—';
    this.maxText = '—';
    this.okText = '—';
    this.measuring = true;
    try {
      const ip: string = await PortScanService.resolveHost(host);
      if (ip.length === 0) {
        this.clue = `目标解析失败：${host}`;
        return;
      }
      this.targetIp = ip;
      const summary: DelaySummary = await PortScanService.measureDelay(ip, port, rounds);
      // DelaySummary 没有 state 字段：total > 0 且 lost === total 表示没有任何有效样本
      // （端口未开放或目标不可达），此时不给出 min/avg/max，避免把 0 ms 当成结果。
      if (summary.total === 0 || summary.lost === summary.total) {
        this.clue = `${ip}:${port} 无有效样本（端口未开放或目标不可达）`;
        return;
      }
      this.hasSample = true;
      this.minText = `${summary.min} ms`;
      this.avgText = `${summary.avg} ms`;
      this.maxText = `${summary.max} ms`;
      this.okText = `${summary.total - summary.lost}/${summary.total}`;
    } finally {
      this.measuring = false;
    }
  }

  @Builder
  rowMin() {
    Row() {
      Text('最快')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .width(80)
      Text(this.minText)
        .fontSize(14)
        .fontFamily('HarmonyOS Sans Mono')
        .layoutWeight(1)
        .textAlign(TextAlign.End)
    }
    .width('100%')
    .padding({ top: 6, bottom: 6 })
  }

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
  rowMax() {
    Row() {
      Text('最慢')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .width(80)
      Text(this.maxText)
        .fontSize(14)
        .fontFamily('HarmonyOS Sans Mono')
        .layoutWeight(1)
        .textAlign(TextAlign.End)
    }
    .width('100%')
    .padding({ top: 6, bottom: 6 })
  }

  @Builder
  rowOk() {
    Row() {
      Text('成功')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .width(80)
      Text(this.okText)
        .fontSize(14)
        .fontFamily('HarmonyOS Sans Mono')
        .layoutWeight(1)
        .textAlign(TextAlign.End)
    }
    .width('100%')
    .padding({ top: 6, bottom: 6 })
  }

  build() {
    Scroll() {
      Column() {
        Text('Ping')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .width('100%')
          .padding({ bottom: 4 })

        Text('实测为 TCP 握手延迟（非 ICMP），需要指定端口。')
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'))
          .width('100%')
          .padding({ bottom: 12 })

        TextInput({ text: this.target, placeholder: '目标 IP 或域名' })
          .width('100%')
          .height(40)
          .enabled(!this.measuring)
          .onChange((v: string) => {
            this.target = v;
          })

        Row() {
          TextInput({ text: this.portText, placeholder: '端口' })
            .layoutWeight(1)
            .height(40)
            .type(InputType.Number)
            .enabled(!this.measuring)
            .onChange((v: string) => {
              this.portText = v;
            })
          TextInput({ text: this.roundsText, placeholder: '次数' })
            .layoutWeight(1)
            .height(40)
            .type(InputType.Number)
            .margin({ left: 8 })
            .enabled(!this.measuring)
            .onChange((v: string) => {
              this.roundsText = v;
            })
        }
        .width('100%')
        .margin({ top: 8 })

        Button(this.measuring ? '测量中…' : '开始 Ping')
          .width('100%')
          .height(40)
          .margin({ top: 12 })
          .enabled(!this.measuring)
          .onClick(() => {
            this.measure();
          })

        if (this.targetIp.length > 0) {
          Text(`目标 IP：${this.targetIp}`)
            .fontSize(12)
            .fontColor($r('app.color.text_secondary'))
            .width('100%')
            .margin({ top: 8 })
        }

        if (this.hasSample) {
          Column() {
            this.rowMin()
            this.rowAvg()
            this.rowMax()
            this.rowOk()
          }
          .cardStyle()
          .margin({ top: 12 })
        }

        if (this.clue.length > 0) {
          Text(this.clue)
            .fontSize(13)
            .fontColor($r('app.color.state_timeout'))
            .width('100%')
            .margin({ top: 8 })
        }
      }
      .width('100%')
      .padding(16)
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .align(Alignment.Top)
  }
}

@Extend(Column)
function cardStyle() {
  .width('100%')
  .padding({ left: 12, right: 12, top: 4, bottom: 4 })
  .borderRadius(12)
  .backgroundColor($r('app.color.card_bg'))
}
