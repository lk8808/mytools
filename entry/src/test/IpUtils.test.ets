import { describe, it, expect } from '@ohos/hypium';
import { prefixToMask, isValidIPv4, isIPv6Literal, parsePortExpr, formatRate, formatBytes }
  from '../main/ets/common/IpUtils';

export default function ipUtilsTest() {
  describe('ipUtils', () => {
    it('prefixToMask_converts_common_prefixes', 0, () => {
      expect(prefixToMask(24)).assertEqual('255.255.255.0');
      expect(prefixToMask(16)).assertEqual('255.255.0.0');
      expect(prefixToMask(32)).assertEqual('255.255.255.255');
      expect(prefixToMask(0)).assertEqual('0.0.0.0');
      expect(prefixToMask(20)).assertEqual('255.255.240.0');
    });

    it('prefixToMask_rejects_invalid', 0, () => {
      expect(prefixToMask(-1)).assertEqual('');
      expect(prefixToMask(33)).assertEqual('');
    });

    it('isValidIPv4_accepts_and_rejects', 0, () => {
      expect(isValidIPv4('192.168.1.1')).assertTrue();
      expect(isValidIPv4('0.0.0.0')).assertTrue();
      expect(isValidIPv4('255.255.255.255')).assertTrue();
      expect(isValidIPv4('256.1.1.1')).assertFalse();
      expect(isValidIPv4('192.168.1')).assertFalse();
      expect(isValidIPv4('abc')).assertFalse();
      expect(isValidIPv4('')).assertFalse();
    });

    it('isIPv6Literal_detects_by_colon', 0, () => {
      expect(isIPv6Literal('fe80::1')).assertTrue();
      expect(isIPv6Literal('192.168.1.1')).assertFalse();
    });

    it('parsePortExpr_parses_ranges_and_lists', 0, () => {
      expect(parsePortExpr('80,443')).assertDeepEquals([80, 443]);
      expect(parsePortExpr('1-5')).assertDeepEquals([1, 2, 3, 4, 5]);
      expect(parsePortExpr('80, 1-3, 80')).assertDeepEquals([1, 2, 3, 80]);
      expect(parsePortExpr('').length).assertEqual(0);
      expect(parsePortExpr('abc').length).assertEqual(0);
      expect(parsePortExpr('70000').length).assertEqual(0);
      expect(parsePortExpr('5-1').length).assertEqual(0);
    });

    it('parsePortExpr_sorts_and_dedupes', 0, () => {
      expect(parsePortExpr('443,80,80')).assertDeepEquals([80, 443]);
    });

    it('formatRate_renders_mbps', 0, () => {
      expect(formatRate(125000000)).assertEqual('1000.00 Mbps');
      expect(formatRate(1250000)).assertEqual('10.00 Mbps');
      expect(formatRate(0)).assertEqual('0.00 Mbps');
    });

    it('formatBytes_renders_units', 0, () => {
      expect(formatBytes(512)).assertEqual('512 B');
      expect(formatBytes(2048)).assertEqual('2.0 KB');
      expect(formatBytes(52428800)).assertEqual('50.0 MB');
    });
  });
}
