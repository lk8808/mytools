import { describe, it, expect } from '@ohos/hypium';
import { SpeedMath } from '../main/ets/common/SpeedMath';
import { SpeedSample, SpeedResult } from '../main/ets/model/NetworkModels';

export default function speedMathTest() {
  describe('speedMath', () => {
    it('computeResult_averages_bytes_over_duration', 0, () => {
      const samples: Array<SpeedSample> = [
        { elapsedMs: 0, bytes: 0 },
        { elapsedMs: 1000, bytes: 1000 }
      ];
      const r: SpeedResult = SpeedMath.computeResult(samples, 4000, 2000);
      expect(r.avgBps).assertEqual(2000);
      expect(r.totalBytes).assertEqual(4000);
      expect(r.durationMs).assertEqual(2000);
    });

    it('computeResult_empty_samples_is_zero', 0, () => {
      const r: SpeedResult = SpeedMath.computeResult([], 0, 0);
      expect(r.avgBps).assertEqual(0);
      expect(r.peakBps).assertEqual(0);
    });

    it('peakBps_takes_max_window_speed', 0, () => {
      const samples: Array<SpeedSample> = [
        { elapsedMs: 0, bytes: 0 },
        { elapsedMs: 200, bytes: 200 },
        { elapsedMs: 400, bytes: 1200 }
      ];
      // 第一窗 200B/200ms=1000B/s；第二窗 1000B/200ms=5000B/s
      expect(SpeedMath.peakBps(samples)).assertEqual(5000);
    });

    it('peakBps_ignores_non_positive_spans', 0, () => {
      const samples: Array<SpeedSample> = [
        { elapsedMs: 100, bytes: 500 },
        { elapsedMs: 100, bytes: 500 }
      ];
      expect(SpeedMath.peakBps(samples)).assertEqual(0);
    });
  });
}
