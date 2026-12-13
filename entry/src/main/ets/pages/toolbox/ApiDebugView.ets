import { ApiDebugService } from '../../features/ApiDebugService';
import { ApiResult, HeaderPair } from '../../model/NetworkModels';
import { API_METHODS, API_DEFAULT_HEADERS, API_TIMEOUT_MS } from '../../common/Constants';

/**
 * API 接口调试。
 * 只做「发一次请求、看结果」：不保存历史、不做 JSON 高亮、不管理 Cookie。
 * 注意 http.RequestMethod 枚举里没有 PATCH，因此方法列表里也没有它。
 */
@ComponentV2
export struct ApiDebugView {
  @Local method: string = 'GET';
  @Local urlText: string = '';
  @Local headersText: string = API_DEFAULT_HEADERS;
  @Local bodyText: string = '';
  @Local sending: boolean = false;
  @Local statusText: string = '';
  @Local costText: string = '';
  @Local respText: string = '';
  @Local errorText: string = '';

  private hasBody(): boolean {
    return this.method === 'POST' || this.method === 'PUT';
  }

  private async send(): Promise<void> {
    if (this.sending) {
      return;
    }
    this.sending = true;
    this.statusText = '';
    this.costText = '';
    this.respText = '';
    this.errorText = '';
    try {
      const pairs: Array<HeaderPair> = ApiDebugService.parseHeaders(this.headersText);
      const result: ApiResult = await ApiDebugService.send({
        method: this.method,
        url: this.urlText,
        headers: pairs,
        body: this.bodyText
      });
      if (!result.ok) {
        this.errorText = result.error;
        return;
      }
      this.statusText = `${result.status}`;
      this.costText = `${result.costMs} ms`;
      this.respText = result.body.length > 0 ? result.body : '(空响应体)';
    } finally {
      this.sending = false;
    }
  }

  @Builder
  rowStatus() {
    Row() {
      Text('状态码')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .width(80)
      Text(this.statusText)
        .fontSize(14)
        .fontFamily('HarmonyOS Sans Mono')
        .layoutWeight(1)
        .textAlign(TextAlign.End)
    }
    .width('100%')
    .padding({ top: 6, bottom: 6 })
  }

  @Builder
  rowCost() {
    Row() {
      Text('耗时')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .width(80)
      Text(this.costText)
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
        Text('API 接口调试')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .width('100%')
          .padding({ bottom: 4 })

        Text(`直接发一次 HTTP 请求，超时 ${API_TIMEOUT_MS / 1000} 秒。不支持 PATCH（SDK 方法枚举里没有）。`)
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'))
          .width('100%')
          .padding({ bottom: 12 })

        Flex({ wrap: FlexWrap.Wrap }) {
          ForEach(API_METHODS, (m: string) => {
            Text(m)
              .fontSize(13)
              .padding({ left: 10, right: 10, top: 6, bottom: 6 })
              .borderRadius(12)
              .backgroundColor(this.method === m ? $r('app.color.state_open') : $r('app.color.card_bg'))
              .fontColor(this.method === m ? Color.White : $r('app.color.text_secondary'))
              .margin({ right: 8, bottom: 8 })
              .onClick(() => {
                if (!this.sending) {
                  this.method = m;
                }
              })
          }, (m: string) => m)
        }
        .width('100%')

        TextInput({ text: this.urlText, placeholder: '请求地址，如 https://example.com/api' })
          .width('100%')
          .height(40)
          .enabled(!this.sending)
          .onChange((v: string) => {
            this.urlText = v;
          })

        Text('请求头（每行 Key: Value）')
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'))
          .width('100%')
          .margin({ top: 12, bottom: 4 })

        TextArea({ text: this.headersText, placeholder: 'Key: Value' })
          .width('100%')
          .height(88)
          .enabled(!this.sending)
          .onChange((v: string) => {
            this.headersText = v;
          })

        Text('请求体（仅 POST / PUT 生效）')
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'))
          .width('100%')
          .margin({ top: 12, bottom: 4 })

        TextArea({ text: this.bodyText, placeholder: '{"key":"value"}' })
          .width('100%')
          .height(88)
          .enabled(!this.sending && this.hasBody())
          .onChange((v: string) => {
            this.bodyText = v;
          })

        Button(this.sending ? '发送中…' : '发送请求')
          .width('100%')
          .height(44)
          .margin({ top: 12 })
          .enabled(!this.sending)
          .onClick(() => {
            this.send();
          })

        if (this.errorText.length > 0) {
          Text(`请求失败：${this.errorText}`)
            .fontSize(13)
            .fontColor($r('app.color.state_timeout'))
            .width('100%')
            .margin({ top: 12 })
        }

        if (this.statusText.length > 0) {
          Column() {
            this.rowStatus()
            this.rowCost()
          }
          .width('100%')
          .padding({ left: 12, right: 12 })
          .borderRadius(12)
          .backgroundColor($r('app.color.card_bg'))
          .margin({ top: 12 })

          Text('响应体')
            .fontSize(12)
            .fontColor($r('app.color.text_secondary'))
            .width('100%')
            .margin({ top: 12, bottom: 4 })

          Scroll() {
            Text(this.respText)
              .fontSize(12)
              .fontFamily('HarmonyOS Sans Mono')
              .width('100%')
              .copyOption(CopyOptions.LocalDevice)
          }
          .width('100%')
          .height(220)
          .padding(12)
          .borderRadius(12)
          .backgroundColor($r('app.color.card_bg'))
          .scrollBar(BarState.Auto)
          .align(Alignment.TopStart)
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
