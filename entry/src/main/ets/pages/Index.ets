import { HomeView } from './home/HomeView';
import { ToolboxView } from './toolbox/ToolboxView';
import { MineView } from './mine/MineView';

/**
 * 三页签外壳：首页（网络信息 + 测速）、工具箱（Ping / 端口扫描 / API 调试）、我的。
 * preferences 的读写已下沉到各自组件，这里不再持有任何数据。
 */
@Entry
@ComponentV2
struct Index {
  @Local currentIndex: number = 0;

  build() {
    Tabs({ barPosition: BarPosition.End, index: this.currentIndex }) {
      TabContent() {
        HomeView()
      }.tabBar('首页')

      TabContent() {
        ToolboxView()
      }.tabBar('工具箱')

      TabContent() {
        MineView()
      }.tabBar('我的')
    }
    .width('100%')
    .height('100%')
    .onChange((index: number) => {
      this.currentIndex = index;
    })
  }
}
