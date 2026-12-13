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

    it('toMbps_and_toMBps_use_decimal_units', 0, () => {
      // 1.25 MB/s = 10 Mbps
      expect(SpeedMath.toMbps(1250000)).assertEqual(10);
      expect(SpeedMath.toMBps(1250000)).assertEqual(1.25);
    });

    it('estimateBandwidth_matches_tier_at_80_percent', 0, () => {
      // 12.5 MB/s = 100 Mbps，恰好达到 100M 档的 80% → 归入 100M
      expect(SpeedMath.estimateBandwidth(12500000)).assertEqual('约 100M 宽带');
      // 10 MB/s = 80 Mbps，同样归入 100M
      expect(SpeedMath.estimateBandwidth(10000000)).assertEqual('约 100M 宽带');
      // 9.75 MB/s = 78 Mbps，不足 100M 档的 80%（80 Mbps）→ 落到 50M 档
      expect(SpeedMath.estimateBandwidth(9750000)).assertEqual('约 50M 宽带');
      // 125 MB/s = 1000 Mbps → 1000M 档
      expect(SpeedMath.estimateBandwidth(125000000)).assertEqual('约 1000M 宽带');
    });

    it('estimateBandwidth_reports_below_lowest_tier', 0, () => {
      // 625 KB/s = 5 Mbps，连 10M 档的 80%（8 Mbps）都不到
      expect(SpeedMath.estimateBandwidth(625000)).assertEqual('低于 10M（实测 5.0 Mbps）');
    });
  });
}
