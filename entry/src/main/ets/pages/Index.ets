import { common } from '@kit.AbilityKit';
import { NetworkInfoView } from '../view/NetworkInfoView';
import { SpeedTestView } from '../view/SpeedTestView';
import { PortScanView } from '../view/PortScanView';
import { PrefsStore } from '../common/PrefsStore';

@Entry
@ComponentV2
struct Index {
  @Local currentIndex: number = 0;
  /** 上次的扫描目标，仅在读到非空值时被 preferences 覆盖。 */
  @Local lastTarget: string = '';
  /** 上次的端口表达式；初值保持默认组名 '常用'，让首帧与无持久化时行为一致。 */
  @Local lastPorts: string = '常用';

  aboutToAppear(): void {
    // 本页是数据流的唯一读取方：读到什么就通过 @Param 下发给 PortScanView。
    // 读取失败/无持久化时保持上面的初值，不回写、不报错。
    // catch 与写路径保持一致：读盘失败（文件损坏、权限异常）退回初值即可自愈，
    // 不留启动期的未处理 Promise 拒绝。
    const ctx = this.getUIContext().getHostContext() as common.Context;
    if (ctx === undefined || ctx === null) {
      return;
    }
    PrefsStore.loadTarget(ctx).then((v: string) => {
      if (v.length > 0) {
        this.lastTarget = v;
      }
    }).catch(() => {});
    PrefsStore.loadPorts(ctx).then((v: string) => {
      if (v.length > 0) {
        this.lastPorts = v;
      }
    }).catch(() => {});
  }

  build() {
    Tabs({ barPosition: BarPosition.End, index: this.currentIndex }) {
      TabContent() {
        NetworkInfoView()
      }.tabBar('网络')

      TabContent() {
        SpeedTestView()
      }.tabBar('测速')

      TabContent() {
        PortScanView({ initialTarget: this.lastTarget, initialPorts: this.lastPorts })
      }.tabBar('扫描')
    }
    .width('100%')
    .height('100%')
    .onChange((index: number) => {
      this.currentIndex = index;
    })
  }
}
