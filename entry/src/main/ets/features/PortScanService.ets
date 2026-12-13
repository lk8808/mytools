import { connection, socket } from '@kit.NetworkKit';
import { ScanResult, PortState, DelaySummary } from '../model/NetworkModels';
import { isValidIPv4 } from '../common/IpUtils';
import { SCAN_CONCURRENCY, SCAN_TIMEOUT_MS } from '../common/Constants';

export class PortScanService {
  private cancelled: boolean = false;
  private running: boolean = false;

  cancel(): void {
    this.cancelled = true;
  }

  /** 固定并发池扫描。每完成一个端口回调一次。 */
  async scan(host: string, ports: Array<number>, onResult: (r: ScanResult) => void): Promise<void> {
    // 同一实例同时只允许一轮扫描在跑：重叠调用直接返回，不启动新一轮。
    // 否则本轮的 `cancelled = false` 会让上一轮仍在 await probe 的 worker 复活，
    // 把上一轮的 host/端口结果混进本轮、继续扫完上一轮剩余端口（cancel 被撤销），
    // 且两侧 worker 同时存在会把峰值连接数翻倍。
    if (this.running) {
      return;
    }
    this.running = true;
    try {
      // 同一实例可重复扫描：每轮开场复位标志
      this.cancelled = false;
      // 共享游标。单线程事件循环下 `next = next + 1` 之间不会让出，
      // 因此两个 worker 不会取到同一个 index，无需加锁。
      let next: number = 0;
      const worker = async (): Promise<void> => {
        while (!this.cancelled) {
          const index: number = next;
          next = next + 1;
          if (index >= ports.length) {
            return;
          }
          const r: ScanResult = await PortScanService.probe(host, ports[index], SCAN_TIMEOUT_MS);
          // 跨 await 后重查：cancel() 可能在本次探测期间发生
          if (!this.cancelled) {
            onResult(r);
          }
        }
      };
      // 并发池：只起 SCAN_CONCURRENCY 个 worker，各自由队列驱动，
      // 峰值 fd 数 = SCAN_CONCURRENCY，与端口总数无关。
      const workers: Array<Promise<void>> = [];
      for (let i = 0; i < SCAN_CONCURRENCY; i++) {
        workers.push(worker());
      }
      await Promise.all(workers);
    } finally {
      // 本轮结束（正常完成或抛错）才允许下一轮进入
      this.running = false;
    }
  }

  /** 域名先解析成 IPv4；已是 IPv4 直接返回；失败返回 ''。 */
  static async resolveHost(target: string): Promise<string> {
    if (isValidIPv4(target)) {
      return target;
    }
    try {
      const addrs: Array<connection.NetAddress> = await connection.getAddressesByName(target);
      // 只收 IPv4：含冒号的地址是 IPv6 字面量，family 1 的连接不接受
      for (const a of addrs) {
        if (a.address.indexOf(':') < 0) {
          return a.address;
        }
      }
    } catch (e) {
      return '';
    }
    return '';
  }

  /** 一次 TCP 握手探测。超时按耗时判定，不依赖具体错误码。 */
  static async probe(host: string, port: number, timeoutMs: number): Promise<ScanResult> {
    const startedAt: number = Date.now();
    // tcp 为 null 表示构造失败（本机资源错误），此时无需也无法 close
    let tcp: socket.TCPSocket | null = null;
    try {
      // 构造放在 try 内：本函数对外的逐字约束是「永不 reject」，
      // 构造同步抛出是本函数此前唯一的逃逸路径。
      tcp = socket.constructTCPSocketInstance();
      await tcp.connect({
        address: { address: host, family: 1, port: port },
        timeout: timeoutMs
      });
      return { port: port, state: PortState.OPEN, rttMs: Date.now() - startedAt };
    } catch (e) {
      // 有意不用错误码区分 CLOSED / TIMEOUT：连接失败码在 @kit.NetworkKit 各版本间
      // 不稳定（同一语义可能映射到不同码值），按错误码分支会在升级后静默误判。
      // 改用耗时归因：快速被拒（RST）耗时远小于 timeoutMs → CLOSED；
      // 熬满整个超时窗口才失败 → TIMEOUT。
      // startedAt 早于 connect() 调用，故此处 elapsed 不短于 SDK 内部计时，
      // SDK 内部超时触发时 elapsed 必然 >= timeoutMs。
      // 构造失败时 elapsed ≈ 0，落入同一条判据得到 CLOSED：不为本机资源错误
      // 单独返回 TIMEOUT，避免把「本机没能发起探测」渲染成「目标超时」的探测结论。
      const elapsed: number = Date.now() - startedAt;
      const state: PortState = elapsed >= timeoutMs ? PortState.TIMEOUT : PortState.CLOSED;
      return { port: port, state: state, rttMs: 0 };
    } finally {
      // connect() 无论成功还是被 RST/超时终止，fd 都仍需 close()：POSIX 语义下
      // connect 失败后 socket 依然处于打开状态，只有 close 才真正释放。
      // 1024 端口全拒/全 DROP 时若只 close 成功过的连接，每轮都会积累大量待 GC 的 fd。
      if (tcp !== null) {
        try {
          await tcp.close();
        } catch (e) {
          // 关闭失败不影响本次探测结论（OPEN 的 rttMs 已在 close 之前求值），且此处无法再补救
        }
      }
    }
  }

  /** 对同一目标端口连 rounds 次，统计 TCP 握手延迟。 */
  static async measureDelay(host: string, port: number, rounds: number): Promise<DelaySummary> {
    const rtts: Array<number> = [];
    let lost: number = 0;
    for (let i = 0; i < rounds; i++) {
      const r: ScanResult = await PortScanService.probe(host, port, SCAN_TIMEOUT_MS);
      if (r.state === PortState.OPEN) {
        rtts.push(r.rttMs);
      } else {
        lost = lost + 1;
      }
    }
    const summary: DelaySummary = { min: 0, avg: 0, max: 0, lost: lost, total: rounds };
    if (rtts.length === 0) {
      // 全丢包：min/avg/max 保持 0，避免调用方显示 undefined/NaN
      return summary;
    }
    let sum: number = 0;
    let min: number = rtts[0];
    let max: number = rtts[0];
    for (const v of rtts) {
      sum = sum + v;
      if (v < min) {
        min = v;
      }
      if (v > max) {
        max = v;
      }
    }
    summary.min = min;
    summary.max = max;
    summary.avg = Math.round(sum / rtts.length);
    return summary;
  }
}
