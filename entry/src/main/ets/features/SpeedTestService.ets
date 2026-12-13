import { http } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { SpeedMath } from '../common/SpeedMath';
import { SpeedSample, SpeedResult, SpeedOutcome, SpeedFailReason } from '../model/NetworkModels';
import { SPEED_DURATION_MS, SPEED_SAMPLE_INTERVAL_MS } from '../common/Constants';

/**
 * 下行测速。
 *
 * 必须用 requestInStream()：`dataReceive` / `dataReceiveProgress` 这些事件只对**流式响应**生效；
 * 用 request()（一次性缓冲整个响应）时进度回调不会触发，累计字节恒为 0，
 * 表现为「测速永远失败」且看起来像测速源不可用。这一点由 SDK 声明文本确认：
 * "Registers an observer for events indicating progress of receiving HTTP streaming responses."
 */
export class SpeedTestService {
  private running: boolean = false;
  private request: http.HttpRequest | null = null;

  get isRunning(): boolean {
    return this.running;
  }

  /**
   * 跑一次下行测速。
   * @param url 测速源地址（页面上可改）
   * @param onSample 采样回调，约每 SPEED_SAMPLE_INTERVAL_MS 一次
   */
  async start(url: string, onSample: (s: SpeedSample) => void): Promise<SpeedOutcome> {
    const source: string = url.trim();
    if (source.length === 0) {
      return {
        result: null, reason: SpeedFailReason.INVALID_URL, status: 0, message: '请填写测速源地址'
      };
    }
    if (this.running) {
      return {
        result: null, reason: SpeedFailReason.NETWORK, status: 0, message: '已有测速在进行'
      };
    }
    this.running = true;

    const samples: Array<SpeedSample> = [];
    let totalBytes: number = 0;
    let startMs: number = 0;
    let lastSampleMs: number = 0;
    let status: number = 0;
    let networkError: string = '';
    // 可能为 null：createHttp() 自身失败时 finally 必须跳过 off/destroy
    let req: http.HttpRequest | null = null;

    try {
      // 构造移入 try：createHttp() 同步抛出时 finally 仍能复位 running
      const r: http.HttpRequest = http.createHttp();
      req = r;
      this.request = r;

      // 流式分片到达即累加；第一个分片的时刻就是计时起点（不含 TCP/TLS 建连）
      r.on('dataReceive', (buf: ArrayBuffer) => {
        const now: number = Date.now();
        totalBytes = totalBytes + buf.byteLength;
        if (startMs === 0) {
          startMs = now;
          lastSampleMs = now;
          samples.push({ elapsedMs: 0, bytes: 0 });
          return;
        }
        const elapsed: number = now - startMs;
        if (now - lastSampleMs >= SPEED_SAMPLE_INTERVAL_MS) {
          lastSampleMs = now;
          const sample: SpeedSample = { elapsedMs: elapsed, bytes: totalBytes };
          samples.push(sample);
          onSample(sample);
        }
        if (elapsed >= SPEED_DURATION_MS) {
          try {
            r.destroy();
          } catch (e) {
            // 已结束，忽略
          }
        }
      });

      status = await r.requestInStream(source, {
        method: http.RequestMethod.GET,
        usingCache: false,
        connectTimeout: 8000,
        readTimeout: SPEED_DURATION_MS + 5000
      });
    } catch (e) {
      const err: BusinessError = e as BusinessError;
      networkError = err.code === undefined ? '网络异常或已中断' : `${err.code}: ${err.message}`;
    } finally {
      if (req !== null) {
        try {
          req.off('dataReceive');
        } catch (e) {
          // 部分 SDK 版本 off 需要传 callback，取消失败不影响已采集的数据
        }
      }
      // 先复位状态再 destroy()：destroy() 抛错也不能让服务永久卡在 running
      this.running = false;
      this.request = null;
      if (req !== null) {
        try {
          req.destroy();
        } catch (e) {
          // 用户按「停止」时同一实例已被 destroy()，二次 destroy 抛错同样不影响状态复位
        }
      }
    }

    const duration: number = startMs === 0 ? 0 : Date.now() - startMs;
    if (totalBytes > 0) {
      const result: SpeedResult = SpeedMath.computeResult(samples, totalBytes, duration);
      return { result: result, reason: SpeedFailReason.NONE, status: status, message: '' };
    }
    // 零字节：把三种原因分开报，避免一律显示「测速源不可用」把真相盖住
    if (networkError.length > 0) {
      return {
        result: null, reason: SpeedFailReason.NETWORK, status: status, message: networkError
      };
    }
    if (status >= 400) {
      return {
        result: null, reason: SpeedFailReason.HTTP_STATUS, status: status,
        message: `测速源返回 HTTP ${status}`
      };
    }
    return {
      result: null, reason: SpeedFailReason.NO_DATA, status: status,
      message: `测速源未返回数据（响应码 ${status}）`
    };
  }

  stop(): void {
    if (this.request !== null) {
      try {
        this.request.destroy();
      } catch (e) {
        // 已销毁则忽略
      }
    }
  }
}
