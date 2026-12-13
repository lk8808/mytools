import { connection, http } from '@kit.NetworkKit';
import { wifiManager } from '@kit.ConnectivityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { NetEnv, WifiInfo, PublicIpInfo } from '../model/NetworkModels';
import { PUBLIC_IP_APIS, HTTP_TIMEOUT_MS } from '../common/Constants';
import { prefixToMask, isIPv6Literal } from '../common/IpUtils';

/** myip.ipip.net/json 的 data 段。 */
interface IpIpNetData {
  ip?: string;
  location?: Array<string>;
}

/** 两个候选源返回体的并集：ipip 用 data.*，ipify 用顶层 ip。 */
interface PublicIpRaw {
  ip?: string;
  data?: IpIpNetData;
}

export class NetworkInfoService {
  /**
   * 无默认网络、或读取失败时返回 null，由调用方整页降级。
   * connection 的四个 *Sync 接口会抛出 201/2100001/2100002/2100003（handle 失效、
   * 连接服务失败、系统内部错误），属于本机环境态错误，因此在函数粒度统一兜底为 null。
   */
  static loadEnv(): NetEnv | null {
    try {
      if (!connection.hasDefaultNetSync()) {
        return null;
      }
      const handle: connection.NetHandle = connection.getDefaultNetSync();
      const props: connection.ConnectionProperties = connection.getConnectionPropertiesSync(handle);

      let ipv4: string = '';
      let ipv6: string = '';
      let subnetMask: string = '';
      for (const link of props.linkAddresses) {
        const addr: string = link.address.address;
        if (isIPv6Literal(addr)) {
          if (ipv6.length === 0) {
            ipv6 = addr;
          }
        } else if (ipv4.length === 0) {
          ipv4 = addr;
          subnetMask = prefixToMask(link.prefixLength);
        }
      }

      const dns: Array<string> = [];
      for (const d of props.dnses) {
        if (d.address.length > 0) {
          dns.push(d.address);
        }
      }

      // 默认网络没给出 IPv6 / DNS 时，到其他已连接网络上补齐。
      // 只读默认网络会漏掉「蜂窝做默认网络、Wi-Fi 上另有 IPv6」这类多网络场景。
      if (ipv6.length === 0 || dns.length === 0) {
        const other: connection.ConnectionProperties | null = NetworkInfoService.otherProps(handle);
        if (other !== null) {
          if (ipv6.length === 0) {
            for (const link of other.linkAddresses) {
              if (isIPv6Literal(link.address.address)) {
                ipv6 = link.address.address;
                break;
              }
            }
          }
          if (dns.length === 0) {
            for (const d of other.dnses) {
              if (d.address.length > 0) {
                dns.push(d.address);
              }
            }
          }
        }
      }

      return {
        ipv4: ipv4,
        ipv6: ipv6,
        subnetMask: subnetMask,
        gateway: NetworkInfoService.defaultGateway(props.routes),
        dns: dns,
        ipv4Valid: props.isIPv4LinkValid ?? true,
        ipv6Valid: props.isIPv6LinkValid ?? true
      };
    } catch (e) {
      return null;
    }
  }

  /** 取第一个「非默认网络」的连接属性，用于补齐默认网络缺失的 IPv6 / DNS。 */
  private static otherProps(defaultHandle: connection.NetHandle): connection.ConnectionProperties | null {
    try {
      const nets: Array<connection.NetHandle> = connection.getAllNetsSync();
      for (const h of nets) {
        if (h.netId === defaultHandle.netId) {
          continue;
        }
        const p: connection.ConnectionProperties = connection.getConnectionPropertiesSync(h);
        if (p.linkAddresses.length > 0 || p.dnses.length > 0) {
          return p;
        }
      }
    } catch (e) {
      return null;
    }
    return null;
  }

  /**
   * 网关地址。判定顺序：IPv4 默认路由 → IPv6 默认路由 → 任意带非空网关的路由。
   *
   * 不再硬性依赖 `hasGateway`：该字段在部分机型/版本上对默认路由也不置真，
   * 硬依赖会让网关恒为空。真正的判据是「网关地址非空且不是 0.0.0.0 / :: 这种占位」。
   */
  static defaultGateway(routes: Array<connection.RouteInfo>): string {
    let v4: string = '';
    let v6: string = '';
    let any: string = '';
    for (const r of routes) {
      const gw: string = r.gateway === undefined ? '' : r.gateway.address;
      const gwOk: boolean = gw.length > 0 && gw !== '0.0.0.0' && gw !== '::';
      if (!gwOk) {
        continue;
      }
      if (any.length === 0) {
        any = gw;
      }
      if (!r.isDefaultRoute) {
        continue;
      }
      const dest: string = r.destination.address.address;
      if (dest === '0.0.0.0' && v4.length === 0) {
        v4 = gw;
      } else if (dest === '::' && v6.length === 0) {
        v6 = gw;
      }
    }
    if (v4.length > 0) {
      return v4;
    }
    return v6.length > 0 ? v6 : any;
  }

  /**
   * 诊断：把系统上报的原始网络数据导出成文本，用于判断「字段为空」是系统没上报、
   * 还是本应用解析有误。界面里以可折叠区域展示，可长按复制。
   */
  static dumpDiagnostics(): Array<string> {
    const lines: Array<string> = [];
    try {
      const hasNet: boolean = connection.hasDefaultNetSync();
      lines.push(`hasDefaultNet: ${hasNet}`);
      if (!hasNet) {
        return lines;
      }
      const handle: connection.NetHandle = connection.getDefaultNetSync();
      lines.push(`defaultNetId: ${handle.netId}`);

      const nets: Array<connection.NetHandle> = connection.getAllNetsSync();
      const ids: Array<string> = [];
      for (const h of nets) {
        ids.push(`${h.netId}`);
      }
      lines.push(`allNetIds: ${ids.join(', ')}`);

      const props: connection.ConnectionProperties = connection.getConnectionPropertiesSync(handle);
      lines.push(`interfaceName: ${props.interfaceName}`);
      lines.push(`mtu: ${props.mtu}`);
      lines.push(`isIPv4LinkValid: ${props.isIPv4LinkValid}, isIPv6LinkValid: ${props.isIPv6LinkValid}`);

      lines.push(`linkAddresses (${props.linkAddresses.length}):`);
      for (let i = 0; i < props.linkAddresses.length; i++) {
        const link: connection.LinkAddress = props.linkAddresses[i];
        const addr: string = link.address.address;
        lines.push(`  [${i}] ${addr} /${link.prefixLength} ${isIPv6Literal(addr) ? 'v6' : 'v4'}`);
      }

      lines.push(`routes (${props.routes.length}):`);
      for (let i = 0; i < props.routes.length; i++) {
        const r: connection.RouteInfo = props.routes[i];
        const gw: string = r.gateway === undefined ? '(null)' : (r.gateway.address.length > 0 ? r.gateway.address : '(empty)');
        lines.push(`  [${i}] default=${r.isDefaultRoute} hasGw=${r.hasGateway} ` +
          `dest=${r.destination.address.address}/${r.destination.prefixLength} gw=${gw}`);
      }

      lines.push(`dnses (${props.dnses.length}):`);
      for (let i = 0; i < props.dnses.length; i++) {
        lines.push(`  [${i}] ${props.dnses[i].address}`);
      }
    } catch (e) {
      const err: BusinessError = e as BusinessError;
      lines.push(`诊断读取异常: ${err.code === undefined ? '' : err.code} ${err.message}`);
    }
    return lines;
  }

  /** 非 Wi-Fi 网络下 getLinkedInfo 会抛错，此时返回 null，由调用方隐藏卡片。 */
  static async loadWifi(): Promise<WifiInfo | null> {
    try {
      const info: wifiManager.WifiLinkedInfo = await wifiManager.getLinkedInfo();
      return {
        ssid: info.ssid,
        linkSpeedMbps: info.linkSpeed
      };
    } catch (e) {
      return null;
    }
  }

  /** 按 PUBLIC_IP_APIS 顺序尝试，全部失败返回 null。 */
  static async loadPublicIp(): Promise<PublicIpInfo | null> {
    for (const url of PUBLIC_IP_APIS) {
      let req: http.HttpRequest | null = null;
      try {
        req = http.createHttp();
        const resp: http.HttpResponse = await req.request(url, {
          method: http.RequestMethod.GET,
          expectDataType: http.HttpDataType.STRING,
          usingCache: false,
          connectTimeout: HTTP_TIMEOUT_MS,
          readTimeout: HTTP_TIMEOUT_MS
        });
        const body: string = resp.result as string;
        const parsed: PublicIpRaw = JSON.parse(body) as PublicIpRaw;
        if (parsed.data !== undefined && parsed.data.ip !== undefined && parsed.data.ip.length > 0) {
          const location: Array<string> = parsed.data.location ?? [];
          return { ip: parsed.data.ip, location: location.join(' ') };
        }
        if (parsed.ip !== undefined && parsed.ip.length > 0) {
          return { ip: parsed.ip, location: '' };
        }
      } catch (e) {
        // 该源失败，继续下一个
      } finally {
        if (req !== null) {
          req.destroy();
        }
      }
    }
    return null;
  }
}
