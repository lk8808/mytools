import { NetworkInfoView } from './NetworkInfoView';
import { SpeedTestView } from './SpeedTestView';

/**
 * 首页：网络信息 + 测速。
 * 两个子组件都已改成高度自适应（不再各自滚动），整页滚动由这里的 Scroll 统一负责。
 */
@ComponentV2
export struct HomeView {
  build() {
    Scroll() {
      Column() {
        NetworkInfoView()
        Divider()
          .color($r('app.color.card_bg'))
        SpeedTestView()
      }
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .align(Alignment.Top)
  }
}
