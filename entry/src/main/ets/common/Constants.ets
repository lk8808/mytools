import { PortGroup } from '../model/NetworkModels';

/**
 * 测速源默认值。仅下行。页面上可以改成自己的地址，改后写入 preferences。
 * 取 100 MB：高带宽（≥500M）下 50 MB 会在 1 秒内下完，样本太短会让 TCP 慢启动占比过高、结果偏低。
 */
export const SPEED_TEST_URL: string = 'https://speed.cloudflare.com/__down?bytes=104857600';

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

/** Ping 页的默认值与上限。 */
export const PING_DEFAULT_PORT: number = 80;
export const PING_DEFAULT_ROUNDS: number = 4;
export const PING_MAX_ROUNDS: number = 10;

/** API 调试页超时（毫秒）。 */
export const API_TIMEOUT_MS: number = 15000;

/** API 调试支持的请求方法。注意 http.RequestMethod 枚举里没有 PATCH。 */
export const API_METHODS: Array<string> = ['GET', 'POST', 'PUT', 'DELETE', 'HEAD', 'OPTIONS'];

/** 默认请求头（新建请求时预填）。 */
export const API_DEFAULT_HEADERS: string = 'Accept: application/json';

/** 开源仓库地址，「我的」页展示。 */
export const REPO_URL: string = 'https://github.com/lk8808/mytools';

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
export const PREFS_KEY_SPEED_URL: string = 'lastSpeedUrl';
