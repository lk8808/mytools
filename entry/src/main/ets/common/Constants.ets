import { PortGroup } from '../model/NetworkModels';

/** 测速源。仅下行。真机不可达时只改这一行。 */
export const SPEED_TEST_URL: string = 'https://speed.cloudflare.com/__down?bytes=52428800';

/** 公网出口 IP 候选接口，按顺序尝试，首个成功即用。 */
export const PUBLIC_IP_APIS: Array<string> = [
  'https://myip.ipip.net/json',
  'https://api.ipify.org?format=json'
];

/** 单次 HTTP 请求的超时（毫秒）。 */
export const HTTP_TIMEOUT_MS: number = 5000;

/** 测速最长时长（毫秒）。 */
export const SPEED_DURATION_MS: number = 15000;

/** 测速采样间隔（毫秒）。 */
export const SPEED_SAMPLE_INTERVAL_MS: number = 200;

/** 端口扫描并发数。勿调大：每个连接占一个 fd。 */
export const SCAN_CONCURRENCY: number = 16;

/** 端口扫描单次连接超时（毫秒）。 */
export const SCAN_TIMEOUT_MS: number = 500;

/** TCP 延迟测量轮次。 */
export const PING_ROUNDS: number = 4;

/** 预设端口组。 */
export const PORT_GROUPS: Array<PortGroup> = [
  { name: 'Web', ports: [80, 443, 8080, 8443] },
  { name: '远程', ports: [22, 23, 3389, 5900] },
  { name: '数据库', ports: [3306, 5432, 6379, 27017] },
  { name: '常用', ports: [21, 22, 53, 80, 123, 443, 445, 3306, 3389, 8080] }
];

/** preferences 文件名与键。 */
export const PREFS_NAME: string = 'nettools';
export const PREFS_KEY_TARGET: string = 'lastTarget';
export const PREFS_KEY_PORTS: string = 'lastPortsExpr';
