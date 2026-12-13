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
