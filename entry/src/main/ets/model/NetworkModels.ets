export interface NetEnv {
  iface: string;
  ipv4: string;
  ipv6: string;
  subnetMask: string;
  gateway: string;
  dns: Array<string>;
  mtu: number;
  netType: string;
  ipv4Valid: boolean;
  ipv6Valid: boolean;
}

export interface WifiInfo {
  ssid: string;
  rssi: number;
  linkSpeedMbps: number;
}

export interface PublicIpInfo {
  ip: string;
  location: string;
}

export interface SpeedSample {
  elapsedMs: number;
  bytes: number;
}

export interface SpeedResult {
  avgBps: number;
  peakBps: number;
  totalBytes: number;
  durationMs: number;
}

export enum PortState {
  OPEN = 'open',
  CLOSED = 'closed',
  TIMEOUT = 'timeout'
}

export interface ScanResult {
  port: number;
  state: PortState;
  rttMs: number;
}

export interface PortGroup {
  name: string;
  ports: Array<number>;
}

export interface DelaySummary {
  min: number;
  avg: number;
  max: number;
  lost: number;
  total: number;
}

/** 测速失败原因。把「源不可达」「源返回错误码」「源成功但零数据」区分开，不再统一报「源不可用」。 */
export enum SpeedFailReason {
  NONE = 'none',
  INVALID_URL = 'invalid_url',
  NETWORK = 'network',
  HTTP_STATUS = 'http_status',
  NO_DATA = 'no_data'
}

/** 测速结果：成功时 result 非空；失败时 reason/message 说明具体原因。 */
export interface SpeedOutcome {
  result: SpeedResult | null;
  reason: SpeedFailReason;
  status: number;
  message: string;
}

/** API 调试：一个请求头键值对。 */
export interface HeaderPair {
  key: string;
  value: string;
}

/** API 调试：一次请求。 */
export interface ApiRequest {
  method: string;
  url: string;
  headers: Array<HeaderPair>;
  body: string;
}

/** API 调试：一次响应。ok 表示拿到响应（不代表状态码 2xx），error 表示请求本身失败。 */
export interface ApiResult {
  ok: boolean;
  status: number;
  costMs: number;
  body: string;
  error: string;
}
