import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { PREFS_NAME, PREFS_KEY_TARGET, PREFS_KEY_PORTS, PREFS_KEY_SPEED_URL } from './Constants';

/**
 * 上次输入的持久化。
 * 每次调用都重新 open，不在内部缓存 store：键很少，缓存实例带来的生命周期问题
 * （如 Context 失效后仍持有旧 store）比省一次 open 的收益更大。
 */
export class PrefsStore {
  private static async open(ctx: common.Context): Promise<preferences.Preferences> {
    return await preferences.getPreferences(ctx, PREFS_NAME);
  }

  private static async read(ctx: common.Context, key: string): Promise<string> {
    const store: preferences.Preferences = await PrefsStore.open(ctx);
    const value: preferences.ValueType = await store.get(key, '');
    return typeof value === 'string' ? value : '';
  }

  private static async write(ctx: common.Context, key: string, value: string): Promise<void> {
    const store: preferences.Preferences = await PrefsStore.open(ctx);
    await store.put(key, value);
    await store.flush();
  }

  static loadTarget(ctx: common.Context): Promise<string> {
    return PrefsStore.read(ctx, PREFS_KEY_TARGET);
  }

  static loadPorts(ctx: common.Context): Promise<string> {
    return PrefsStore.read(ctx, PREFS_KEY_PORTS);
  }

  static saveTarget(ctx: common.Context, value: string): Promise<void> {
    return PrefsStore.write(ctx, PREFS_KEY_TARGET, value);
  }

  static savePorts(ctx: common.Context, value: string): Promise<void> {
    return PrefsStore.write(ctx, PREFS_KEY_PORTS, value);
  }

  static loadSpeedUrl(ctx: common.Context): Promise<string> {
    return PrefsStore.read(ctx, PREFS_KEY_SPEED_URL);
  }

  static saveSpeedUrl(ctx: common.Context, value: string): Promise<void> {
    return PrefsStore.write(ctx, PREFS_KEY_SPEED_URL, value);
  }
}
