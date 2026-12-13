import { PingView } from './PingView';
import { PortScanView } from './PortScanView';
import { ApiDebugView } from './ApiDebugView';

/** 工具箱里的一项。 */
interface ToolEntry {
  name: string;
  desc: string;
  route: string;
}

const TOOLS: Array<ToolEntry> = [
  { name: 'Ping', desc: 'TCP 握手延迟（非 ICMP），需指定端口', route: 'ping' },
  { name: '端口扫描', desc: '常见端口的开放情况与连通性', route: 'portScan' },
  { name: 'API 接口调试', desc: 'GET / POST / PUT / DELETE / HEAD / OPTIONS', route: 'apiDebug' }
];

/**
 * 工具箱：工具聚合入口。
 * 用 Navigation + NavPathStack 做页面栈，工具页是 NavDestination 而不是独立页面文件，
 * 因此 main_pages.json 里仍然只有 pages/Index。
 */
@ComponentV2
export struct ToolboxView {
  private pathStack: NavPathStack = new NavPathStack();

  private titleOf(route: string): string {
    for (const t of TOOLS) {
      if (t.route === route) {
        return t.name;
      }
    }
    return '工具';
  }

  @Builder
  pageMap(route: string) {
    NavDestination() {
      if (route === 'ping') {
        PingView()
      } else if (route === 'portScan') {
        PortScanView()
      } else if (route === 'apiDebug') {
        ApiDebugView()
      }
    }
    .title(this.titleOf(route))
  }

  build() {
    Navigation(this.pathStack) {
      List({ space: 12 }) {
        ForEach(TOOLS, (t: ToolEntry) => {
          ListItem() {
            Column() {
              Text(t.name)
                .fontSize(16)
                .fontWeight(FontWeight.Medium)
                .width('100%')
              Text(t.desc)
                .fontSize(12)
                .fontColor($r('app.color.text_secondary'))
                .width('100%')
                .margin({ top: 4 })
            }
            .width('100%')
            .padding(14)
            .borderRadius(12)
            .backgroundColor($r('app.color.card_bg'))
            .onClick(() => {
              this.pathStack.pushPathByName(t.route, null);
            })
          }
        }, (t: ToolEntry) => t.route)
      }
      .width('100%')
      .height('100%')
      .padding(16)
      .scrollBar(BarState.Off)
    }
    .title('工具箱')
    .titleMode(NavigationTitleMode.Mini)
    .mode(NavigationMode.Stack)
    .navDestination(this.pageMap)
    .width('100%')
    .height('100%')
  }
}
