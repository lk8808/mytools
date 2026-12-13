/**
 * 纯函数网络工具。不依赖任何 @kit.*，可被本地单元测试直接引用。
 */

/** 前缀长度转点分十进制掩码。非法前缀返回空串。 */
export function prefixToMask(prefix: number): string {
  if (!Number.isInteger(prefix) || prefix < 0 || prefix > 32) {
    return '';
  }
  if (prefix === 0) {
    return '0.0.0.0';
  }
  const value: number = (0xFFFFFFFF << (32 - prefix)) >>> 0;
  return `${(value >>> 24) & 0xFF}.${(value >>> 16) & 0xFF}.${(value >>> 8) & 0xFF}.${value & 0xFF}`;
}

/** 含冒号即视为 IPv6 字面量。 */
export function isIPv6Literal(s: string): boolean {
  return s.indexOf(':') >= 0;
}

/** 严格四段十进制 0..255 校验。 */
export function isValidIPv4(ip: string): boolean {
  const parts: Array<string> = ip.split('.');
  if (parts.length !== 4) {
    return false;
  }
  for (const part of parts) {
    if (part.length === 0 || part.length > 3) {
      return false;
    }
    for (let i = 0; i < part.length; i++) {
      const c: string = part.charAt(i);
      if (c < '0' || c > '9') {
        return false;
      }
    }
    const n: number = Number(part);
    if (n < 0 || n > 255) {
      return false;
    }
  }
  return true;
}

/** 解析端口表达式：逗号分隔的单端口或 a-b 闭区间。去重、去非法、升序。 */
export function parsePortExpr(expr: string): Array<number> {
  const result: Array<number> = [];
  const seen: Set<number> = new Set<number>();
  const tokens: Array<string> = expr.split(',');
  for (const rawToken of tokens) {
    const token: string = rawToken.trim();
    if (token.length === 0) {
      continue;
    }
    const dash: number = token.indexOf('-');
    if (dash > 0) {
      const from: number = Number(token.substring(0, dash).trim());
      const to: number = Number(token.substring(dash + 1).trim());
      if (!Number.isInteger(from) || !Number.isInteger(to) || from < 1 || to > 65535 || from > to) {
        continue;
      }
      for (let p = from; p <= to; p++) {
        if (!seen.has(p)) {
          seen.add(p);
          result.push(p);
        }
      }
    } else {
      const p: number = Number(token);
      if (!Number.isInteger(p) || p < 1 || p > 65535) {
        continue;
      }
      if (!seen.has(p)) {
        seen.add(p);
        result.push(p);
      }
    }
  }
  result.sort((a: number, b: number) => a - b);
  return result;
}

/** 字节/秒转 Mbps 文本，保留两位小数。 */
export function formatRate(bytesPerSec: number): string {
  const mbps: number = bytesPerSec * 8 / 1000000;
  return `${mbps.toFixed(2)} Mbps`;
}

/** 字节/秒转 MB/s 文本（下载速度口径），保留两位小数。 */
export function formatMBps(bytesPerSec: number): string {
  return `${(bytesPerSec / 1000000).toFixed(2)} MB/s`;
}

/** 字节数转 B / KB / MB / GB 文本。 */
export function formatBytes(bytes: number): string {
  if (bytes < 1024) {
    return `${bytes} B`;
  }
  if (bytes < 1024 * 1024) {
    return `${(bytes / 1024).toFixed(1)} KB`;
  }
  if (bytes < 1024 * 1024 * 1024) {
    return `${(bytes / 1048576).toFixed(1)} MB`;
  }
  return `${(bytes / 1073741824).toFixed(1)} GB`;
}
