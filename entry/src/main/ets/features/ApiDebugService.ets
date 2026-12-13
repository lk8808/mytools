import { http } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { ApiRequest, ApiResult, HeaderPair } from '../model/NetworkModels';
import { API_TIMEOUT_MS } from '../common/Constants';

/** API 接口调试：把一次请求发给目标地址，返回状态码、耗时与响应体。 */
export class ApiDebugService {
  /** 文本 → 请求头数组。每行 `Key: Value`；忽略空行与没有冒号的行。 */
  static parseHeaders(text: string): Array<HeaderPair> {
    const result: Array<HeaderPair> = [];
    const lines: Array<string> = text.split('\n');
    for (const line of lines) {
      const trimmed: string = line.trim();
      if (trimmed.length === 0) {
        continue;
      }
      const idx: number = trimmed.indexOf(':');
      if (idx <= 0) {
        continue;
      }
      const key: string = trimmed.substring(0, idx).trim();
      const value: string = trimmed.substring(idx + 1).trim();
      if (key.length === 0) {
        continue;
      }
      result.push({ key: key, value: value });
    }
    return result;
  }

  /** 方法名 → SDK 枚举。注意 http.RequestMethod 没有 PATCH，未知方法回退 GET。 */
  static toRequestMethod(method: string): http.RequestMethod {
    if (method === 'POST') {
      return http.RequestMethod.POST;
    }
    if (method === 'PUT') {
      return http.RequestMethod.PUT;
    }
    if (method === 'DELETE') {
      return http.RequestMethod.DELETE;
    }
    if (method === 'HEAD') {
      return http.RequestMethod.HEAD;
    }
    if (method === 'OPTIONS') {
      return http.RequestMethod.OPTIONS;
    }
    return http.RequestMethod.GET;
  }

  static buildHeader(pairs: Array<HeaderPair>): Record<string, string> {
    const header: Record<string, string> = {};
    for (const p of pairs) {
      header[p.key] = p.value;
    }
    return header;
  }

  static async send(req: ApiRequest): Promise<ApiResult> {
    const url: string = req.url.trim();
    if (url.length === 0) {
      return { ok: false, status: 0, costMs: 0, body: '', error: '请填写请求地址' };
    }
    // 只有 POST/PUT 带 body：GET 带 body 在 HTTP 语义上无意义，http 模块也不会发送
    const hasBody: boolean = req.method === 'POST' || req.method === 'PUT';
    const target: http.HttpRequest = http.createHttp();
    const startedAt: number = Date.now();
    try {
      const options: http.HttpRequestOptions = {
        method: ApiDebugService.toRequestMethod(req.method),
        expectDataType: http.HttpDataType.STRING,
        usingCache: false,
        connectTimeout: API_TIMEOUT_MS,
        readTimeout: API_TIMEOUT_MS,
        header: ApiDebugService.buildHeader(req.headers)
      };
      if (hasBody) {
        options.extraData = req.body;
      }
      const resp: http.HttpResponse = await target.request(url, options);
      const costMs: number = Date.now() - startedAt;
      let text: string = '';
      if (typeof resp.result === 'string') {
        text = resp.result;
      } else if (resp.result !== undefined && resp.result !== null) {
        text = JSON.stringify(resp.result);
      }
      return { ok: true, status: resp.responseCode, costMs: costMs, body: text, error: '' };
    } catch (e) {
      const err: BusinessError = e as BusinessError;
      const message: string = err.code === undefined ? '请求失败' : `${err.code}: ${err.message}`;
      return { ok: false, status: 0, costMs: Date.now() - startedAt, body: '', error: message };
    } finally {
      try {
        target.destroy();
      } catch (e) {
        // 已销毁则忽略
      }
    }
  }
}
