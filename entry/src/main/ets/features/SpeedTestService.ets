import { http } from '@kit.NetworkKit';
import { SpeedMath } from '../common/SpeedMath';
import { SpeedSample, SpeedResult } from '../model/NetworkModels';
import { SPEED_TEST_URL, SPEED_DURATION_MS, SPEED_SAMPLE_INTERVAL_MS } from '../common/Constants';

export class SpeedTestService {
  private running: boolean = false;
  private request: http.HttpRequest | null = null;

  get isRunning(): boolean {
    return this.running;
  }

  /** 跑一次下行测速。失败或用户中断返回 null。 */
  async start(onSample: (s: SpeedSample) => void): Promise<SpeedResult | null> {
    if (this.running) {
      return null;
    }
    this.running = true;

    const samples: Array<SpeedSample> = [];
    let totalBytes: number = 0;
    let startMs: number = 0;
    let lastSampleMs: number = 0;
    // 可能为 null：createHttp() 自身失败时会走到 finally，那里必须跳过 off/destroy
    let req: http.HttpRequest | null = null;

    try {
      // 构造移入 try：createHttp() 同步抛出时 finally 仍能复位 running
      const r: http.HttpRequest = http.createHttp();
      req = r;
      this.request = r;

      r.on('dataReceiveProgress', (info: http.DataReceiveProgressInfo) => {
        const now: number = Date.now();
        // 先累计字节：即使整次下载只派发一次事件，也不会丢失 totalBytes
        totalBytes = info.receiveSize;
        // 计时起点 = 第一个字节到达，不含 TCP/TLS 建连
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
          r.destroy();
        }
      });

      await r.request(SPEED_TEST_URL, {
        method: http.RequestMethod.GET,
        expectDataType: http.HttpDataType.ARRAY_BUFFER,
        usingCache: false,
        connectTimeout: 8000,
        readTimeout: SPEED_DURATION_MS + 5000
      });
    } catch (e) {
      // 中断或网络错误：此处不裁决成败，统一由下方 totalBytes 判据处理
    } finally {
      if (req !== null) {
        try {
          req.off('dataReceiveProgress');
        } catch (e) {
          // 部分 SDK 版本 off 需要传 callback，取消失败不影响已采集的数据
        }
      }
      // 先复位状态再 destroy()：destroy() 若抛错也不能让服务永久卡在 running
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

    if (totalBytes === 0) {
      return null;
    }
    const duration: number = startMs === 0 ? 0 : Date.now() - startMs;
    return SpeedMath.computeResult(samples, totalBytes, duration);
  }

  stop(): void {
    if (this.request !== null) {
      this.request.destroy();
    }
  }
}
