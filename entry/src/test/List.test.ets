import localUnitTest from './LocalUnit.test';
import ipUtilsTest from './IpUtils.test';
import speedMathTest from './SpeedMath.test';

export default function testsuite() {
  localUnitTest();
  ipUtilsTest();
  speedMathTest();
}
