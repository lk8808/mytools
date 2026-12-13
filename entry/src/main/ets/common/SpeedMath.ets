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
}
