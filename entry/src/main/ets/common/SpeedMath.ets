/**
 * 测速统计纯函数。不依赖任何 @kit.*，可被本地单元测试直接引用。
 */

import { SpeedSample, SpeedResult } from '../model/NetworkModels';

export class SpeedMath {
  static computeResult(samples: Array<SpeedSample>, totalBytes: number, durationMs: number): SpeedResult {
    const avg: number = durationMs > 0 ? totalBytes * 1000 / durationMs : 0;
    return {
      avgBps: avg,
      peakBps: SpeedMath.peakBps(samples),
      totalBytes: totalBytes,
      durationMs: durationMs
    };
  }

  /** 相邻采样点之间的瞬时速度，取最大值。跨度非正的窗口跳过。 */
  static peakBps(samples: Array<SpeedSample>): number {
    let peak: number = 0;
    for (let i = 1; i < samples.length; i++) {
      const dt: number = samples[i].elapsedMs - samples[i - 1].elapsedMs;
      const db: number = samples[i].bytes - samples[i - 1].bytes;
      if (dt <= 0 || db < 0) {
        continue;
      }
      const speed: number = db * 1000 / dt;
      if (speed > peak) {
        peak = speed;
      }
    }
    return peak;
  }

  /** 字节/秒 → Mbps（十进制）。宽带与测速软件都用这个口径。 */
  static toMbps(bytesPerSec: number): number {
    return bytesPerSec * 8 / 1000000;
  }

  /** 字节/秒 → MB/s（十进制）。下载速度常用这个口径。 */
  static toMBps(bytesPerSec: number): number {
    return bytesPerSec / 1000000;
  }

  /**
   * 按实测速度推算宽带档位。
   * 判定规则：实测达到某档位的 80% 即归入该档（链路开销、TCP 慢启动、测速源限速都会让实测低于标称），
   * 取满足条件的最大档位。这只是估算，不等于运营商签约带宽。
   */
  static estimateBandwidth(bytesPerSec: number): string {
    const mbps: number = SpeedMath.toMbps(bytesPerSec);
    // 常见家用/办公宽带档位（Mbps）
    const tiers: Array<number> = [10, 20, 50, 100, 200, 300, 500, 1000, 2000];
    let matched: number = 0;
    for (const tier of tiers) {
      if (mbps >= tier * 0.8) {
        matched = tier;
      }
    }
    if (matched === 0) {
      return `低于 10M（实测 ${mbps.toFixed(1)} Mbps）`;
    }
    return `约 ${matched}M 宽带`;
  }
}
