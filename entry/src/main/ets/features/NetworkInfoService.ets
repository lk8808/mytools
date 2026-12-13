import { connection, http } from '@kit.NetworkKit';
import { wifiManager } from '@kit.ConnectivityKit';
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
      const caps: connection.NetCapabilities = connection.getNetCapabilitiesSync(handle);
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

      return {
        iface: props.interfaceName,
        ipv4: ipv4,
        ipv6: ipv6,
        subnetMask: subnetMask,
        gateway: NetworkInfoService.defaultGateway(props.routes),
        dns: dns,
        mtu: props.mtu,
        netType: NetworkInfoService.netTypeOf(caps.bearerTypes),
        ipv4Valid: props.isIPv4LinkValid ?? true,
        ipv6Valid: props.isIPv6LinkValid ?? true
      };
    } catch (e) {
      return null;
    }
  }

  static netTypeOf(bearerTypes: Array<connection.NetBearType>): string {
    for (const t of bearerTypes) {
      if (t === connection.NetBearType.BEARER_WIFI) {
        return 'Wi-Fi';
      }
      if (t === connection.NetBearType.BEARER_CELLULAR) {
        return '蜂窝网络';
      }
      if (t === connection.NetBearType.BEARER_ETHERNET) {
        return '以太网';
      }
      if (t === connection.NetBearType.BEARER_VPN) {
        return 'VPN';
      }
    }
    return '未知';
  }

  /** 优先 IPv4 默认路由（0.0.0.0），否则 IPv6 默认路由（::），都没有返回 ''。 */
  static defaultGateway(routes: Array<connection.RouteInfo>): string {
    let v4: string = '';
    let v6: string = '';
    for (const r of routes) {
      if (!r.isDefaultRoute || !r.hasGateway) {
        continue;
      }
      const dest: string = r.destination.address.address;
      if (dest === '0.0.0.0' && v4.length === 0) {
        v4 = r.gateway.address;
      } else if (dest === '::' && v6.length === 0) {
        v6 = r.gateway.address;
      }
    }
    return v4.length > 0 ? v4 : v6;
  }

  /** 非 Wi-Fi 网络下 getLinkedInfo 会抛错，此时返回 null，由调用方隐藏卡片。 */
  static async loadWifi(): Promise<WifiInfo | null> {
    try {
      const info: wifiManager.WifiLinkedInfo = await wifiManager.getLinkedInfo();
      return {
        ssid: info.ssid,
        rssi: info.rssi,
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
