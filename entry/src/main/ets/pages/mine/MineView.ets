import { bundleManager } from '@kit.AbilityKit';
import { REPO_URL } from '../../common/Constants';

/** 我的：关于。只展示信息，不碰任何数据。 */
@ComponentV2
export struct MineView {
  @Local versionText: string = '—';
  @Local bundleText: string = '—';

  aboutToAppear(): void {
    try {
      const info: bundleManager.BundleInfo =
        bundleManager.getBundleInfoForSelfSync(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT);
      this.versionText = `${info.versionName} (${info.versionCode})`;
      this.bundleText = info.name;
    } catch (e) {
      this.versionText = '读取失败';
    }
  }

  build() {
    Scroll() {
      Column() {
        Text('开发工具箱')
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .width('100%')

        Text('纯本地的鸿蒙网络工具，无后端、无账号、不采集任何数据。')
          .fontSize(13)
          .fontColor($r('app.color.text_secondary'))
          .width('100%')
          .margin({ top: 6, bottom: 16 })

        Column() {
          this.rowVersion()
          this.rowBundle()
        }
        .cardStyle()

        Column() {
          Text('开源地址')
            .fontSize(14)
            .fontColor($r('app.color.text_secondary'))
            .width('100%')
          Text(REPO_URL)
            .fontSize(14)
            .fontFamily('HarmonyOS Sans Mono')
            .width('100%')
            .margin({ top: 6 })
            .copyOption(CopyOptions.LocalDevice)
        }
        .cardStyle()

        Column() {
          Text('免责声明')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .width('100%')
          Text('端口扫描与 Ping 功能仅可用于扫描你拥有或已获授权的网络与设备；在未授权情况下扫描他人主机可能违法。' +
            '本应用按个人自用定位，不提供任何形式的担保。')
            .fontSize(12)
            .fontColor($r('app.color.text_secondary'))
            .width('100%')
            .margin({ top: 6 })
        }
        .cardStyle()

        Column() {
          Text('关于 Ping')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .width('100%')
          Text('HarmonyOS 第三方应用无法发送 ICMP 报文，也没有 raw socket，因此本应用的 Ping 实测为 TCP 握手延迟：' +
            '它衡量的是「到某个端口的往返时间」，不能等同于「主机是否存活」。')
            .fontSize(12)
            .fontColor($r('app.color.text_secondary'))
            .width('100%')
            .margin({ top: 6 })
        }
        .cardStyle()
      }
      .width('100%')
      .padding(16)
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .align(Alignment.Top)
  }

  // 数值行用无参 @Builder 读 this，避免按值传参不刷新的问题。

  @Builder
  rowVersion() {
    Row() {
      Text('版本')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .width(80)
      Text(this.versionText)
        .fontSize(14)
        .fontFamily('HarmonyOS Sans Mono')
        .layoutWeight(1)
        .textAlign(TextAlign.End)
    }
    .width('100%')
    .padding({ top: 6, bottom: 6 })
  }

  @Builder
  rowBundle() {
    Row() {
      Text('包名')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .width(80)
      Text(this.bundleText)
        .fontSize(14)
        .fontFamily('HarmonyOS Sans Mono')
        .layoutWeight(1)
        .textAlign(TextAlign.End)
        .copyOption(CopyOptions.LocalDevice)
    }
    .width('100%')
    .padding({ top: 6, bottom: 6 })
  }
}

@Extend(Column)
function cardStyle() {
  .width('100%')
  .padding(12)
  .borderRadius(12)
  .backgroundColor($r('app.color.card_bg'))
  .margin({ bottom: 12 })
}
