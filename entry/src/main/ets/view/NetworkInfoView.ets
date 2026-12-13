import { NetworkInfoService } from '../features/NetworkInfoService';
import { NetEnv, WifiInfo, PublicIpInfo } from '../model/NetworkModels';

@ComponentV2
export struct NetworkInfoView {
  @Local loading: boolean = false;
  @Local hasNet: boolean = true;
  @Local env: NetEnv = {
    iface: '', ipv4: '', ipv6: '', subnetMask: '', gateway: '',
    dns: [], mtu: 0, netType: '', ipv4Valid: true, ipv6Valid: true
  };
  @Local wifi: WifiInfo | null = null;
  @Local publicIp: PublicIpInfo | null = null;
  /** 请求代际号：只有最新一轮的异步回调允许写回状态。 */
  @Local reqSeq: number = 0;
  /** 本轮出口 IP 查询是否已落地（成功或失败），用于区分「查询中」与「获取失败」。 */
  @Local ipLoaded: boolean = false;

  aboutToAppear(): void {
    this.refresh();
  }

  refresh(): void {
    const seq: number = this.reqSeq + 1;
    this.reqSeq = seq;
    this.ipLoaded = false;
    this.loading = true;
    try {
      const loaded: NetEnv | null = NetworkInfoService.loadEnv();
      if (loaded === null) {
        this.hasNet = false;
      } else {
        this.hasNet = true;
        this.env = loaded;
      }
    } finally {
      this.loading = false;
    }

    NetworkInfoService.loadWifi().then((w: WifiInfo | null) => {
      if (seq !== this.reqSeq) {
        return;
      }
      this.wifi = w;
    });
    NetworkInfoService.loadPublicIp().then((p: PublicIpInfo | null) => {
      if (seq !== this.reqSeq) {
        return;
      }
      this.publicIp = p;
      this.ipLoaded = true;
    });
  }

  // 数值行一律用「不接收参数的 @Builder 成员方法」：@Builder 按值传参时参数变化不会刷新内部 UI，
  // 只有方法内部直接读取 this.xxx 才能在状态变化后重绘。视觉属性与原全局 infoRow 完全一致。

  @Builder
  rowNetType() {
    Row() {
      Text('连接类型')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .width(96)
      Text(this.env.netType.length > 0 ? this.env.netType : '—')
        .fontSize(14)
        .fontFamily('HarmonyOS Sans Mono')
        .layoutWeight(1)
        .textAlign(TextAlign.End)
        .copyOption(CopyOptions.LocalDevice)
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }

  @Builder
  rowIface() {
    Row() {
      Text('网卡')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .width(96)
      Text(this.env.iface.length > 0 ? this.env.iface : '—')
        .fontSize(14)
        .fontFamily('HarmonyOS Sans Mono')
        .layoutWeight(1)
        .textAlign(TextAlign.End)
        .copyOption(CopyOptions.LocalDevice)
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }

  @Builder
  rowIpv4() {
    Row() {
      Text('IPv4')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .width(96)
      Text(this.env.ipv4.length > 0 ? this.env.ipv4 : '—')
        .fontSize(14)
        .fontFamily('HarmonyOS Sans Mono')
        .layoutWeight(1)
        .textAlign(TextAlign.End)
        .copyOption(CopyOptions.LocalDevice)
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }

  @Builder
  rowSubnetMask() {
    Row() {
      Text('子网掩码')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .width(96)
      Text(this.env.subnetMask.length > 0 ? this.env.subnetMask : '—')
        .fontSize(14)
        .fontFamily('HarmonyOS Sans Mono')
        .layoutWeight(1)
        .textAlign(TextAlign.End)
        .copyOption(CopyOptions.LocalDevice)
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }

  @Builder
  rowIpv6() {
    Row() {
      Text('IPv6')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .width(96)
      Text(this.env.ipv6.length > 0 ? this.env.ipv6 : '—')
        .fontSize(14)
        .fontFamily('HarmonyOS Sans Mono')
        .layoutWeight(1)
        .textAlign(TextAlign.End)
        .copyOption(CopyOptions.LocalDevice)
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }

  @Builder
  rowGateway() {
    Row() {
      Text('网关')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .width(96)
      Text(this.env.gateway.length > 0 ? this.env.gateway : '—')
        .fontSize(14)
        .fontFamily('HarmonyOS Sans Mono')
        .layoutWeight(1)
        .textAlign(TextAlign.End)
        .copyOption(CopyOptions.LocalDevice)
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }

  @Builder
  rowDns() {
    Row() {
      Text('DNS')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .width(96)
      Text(this.env.dns.length > 0 ? this.env.dns.join('  ') : '—')
        .fontSize(14)
        .fontFamily('HarmonyOS Sans Mono')
        .layoutWeight(1)
        .textAlign(TextAlign.End)
        .copyOption(CopyOptions.LocalDevice)
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }

  @Builder
  rowMtu() {
    Row() {
      Text('MTU')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .width(96)
      Text(this.env.mtu > 0 ? `${this.env.mtu}` : '—')
        .fontSize(14)
        .fontFamily('HarmonyOS Sans Mono')
        .layoutWeight(1)
        .textAlign(TextAlign.End)
        .copyOption(CopyOptions.LocalDevice)
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }

  @Builder
  rowWifiSsid() {
    Row() {
      Text('Wi-Fi')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .width(96)
      Text(this.wifi === null ? '—' : (this.wifi.ssid.length > 0 ? this.wifi.ssid : '—'))
        .fontSize(14)
        .fontFamily('HarmonyOS Sans Mono')
        .layoutWeight(1)
        .textAlign(TextAlign.End)
        .copyOption(CopyOptions.LocalDevice)
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }

  @Builder
  rowWifiSignal() {
    Row() {
      Text('信号')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .width(96)
      Text(this.wifi === null ? '—' : `${this.wifi.rssi} dBm`)
        .fontSize(14)
        .fontFamily('HarmonyOS Sans Mono')
        .layoutWeight(1)
        .textAlign(TextAlign.End)
        .copyOption(CopyOptions.LocalDevice)
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }

  @Builder
  rowWifiRate() {
    Row() {
      Text('速率')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .width(96)
      Text(this.wifi === null ? '—' : `${this.wifi.linkSpeedMbps} Mbps`)
        .fontSize(14)
        .fontFamily('HarmonyOS Sans Mono')
        .layoutWeight(1)
        .textAlign(TextAlign.End)
        .copyOption(CopyOptions.LocalDevice)
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }

  @Builder
  rowPublicIp() {
    Row() {
      Text('出口 IP')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .width(96)
      Text(this.ipLoaded
        ? (this.publicIp !== null ? (this.publicIp.ip.length > 0 ? this.publicIp.ip : '—') : '获取失败')
        : '查询中…')
        .fontSize(14)
        .fontFamily('HarmonyOS Sans Mono')
        .layoutWeight(1)
        .textAlign(TextAlign.End)
        .copyOption(CopyOptions.LocalDevice)
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }

  @Builder
  rowLocation() {
    Row() {
      Text('归属地')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .width(96)
      Text(this.publicIp === null ? '—' : (this.publicIp.location.length > 0 ? this.publicIp.location : '—'))
        .fontSize(14)
        .fontFamily('HarmonyOS Sans Mono')
        .layoutWeight(1)
        .textAlign(TextAlign.End)
        .copyOption(CopyOptions.LocalDevice)
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }

  build() {
    Column() {
      Row() {
        Text('网络环境')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)
        Button('刷新')
          .fontSize(14)
          .height(32)
          .enabled(!this.loading)
          .onClick(() => {
            this.refresh();
          })
      }
      .width('100%')
      .padding({ bottom: 12 })

      if (!this.hasNet) {
        Column() {
          Text('当前无网络连接，或网络信息读取失败')
            .fontSize(16)
            .fontColor($r('app.color.text_secondary'))
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column() {
            Column() {
              this.rowNetType()
              this.rowIface()
            }
            .cardStyle()

            Column() {
              this.rowIpv4()
              this.rowSubnetMask()
              this.rowIpv6()
            }
            .cardStyle()

            Column() {
              this.rowGateway()
              this.rowDns()
              this.rowMtu()
            }
            .cardStyle()

            if (this.wifi !== null) {
              Column() {
                this.rowWifiSsid()
                this.rowWifiSignal()
                this.rowWifiRate()
              }
              .cardStyle()
            }

            Column() {
              this.rowPublicIp()
              if (this.publicIp !== null && this.publicIp.location.length > 0) {
                this.rowLocation()
              }
            }
            .cardStyle()
          }
          .width('100%')
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .height('100%')
    .padding(16)
  }
}

@Extend(Column)
function cardStyle() {
  .width('100%')
  .padding({ left: 12, right: 12 })
  .borderRadius(12)
  .backgroundColor($r('app.color.card_bg'))
  .margin({ bottom: 12 })
}
