/**
 * Cross-promotion for MimiSSH (1.5.10): the same developer's SSH terminal.
 *
 * Two entry points share this state (1.5.16, AppGallery review): a one-time delayed
 * popup on the Overview page (due only after 3 days and 3 launches, see PromoLogic;
 * closing it or tapping any button records mimissh.promoDone and it never shows again)
 * and a permanent collapsed card in Settings > About, labelled "推荐应用". No data is collected and no permission is added: the
 * only outward action is opening a link the user tapped (AppGallery detail page of
 * com.catssh.zhisibi first, the official website as fallback), the same openLink pattern
 * the 1.3.0 review prompt already uses for this app's own listing.
 */
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { Store } from './Store';
import { promoDue } from './PromoLogic';

/** AppGallery detail page of MimiSSH (bundleName com.catssh.zhisibi) */
export const MIMISSH_STORE_URL: string = 'https://appgallery.huawei.com/app/detail?id=com.catssh.zhisibi';
/** Official website fallback when the store link cannot be opened */
export const MIMISSH_WEB_URL: string = 'https://aimm.886423.xyz/mimissh/';

const K_FIRST_SEEN: string = 'mimissh.promoFirstSeen';
const K_LAUNCHES: string = 'mimissh.promoLaunches';
const K_DONE: string = 'mimissh.promoDone';

/** open() result codes */
export const PROMO_OPEN_STORE: number = 0;
export const PROMO_OPEN_WEB: number = 1;
export const PROMO_OPEN_FAILED: number = 2;

function logI(msg: string): void {
  console.info('MimiSshPromo: ' + msg);
}

@ObservedV2
export class MimiSshPromo {
  private static inst: MimiSshPromo | null = null;

  static get(): MimiSshPromo {
    if (MimiSshPromo.inst === null) {
      MimiSshPromo.inst = new MimiSshPromo();
    }
    MimiSshPromo.inst.load();
    return MimiSshPromo.inst;
  }

  /** Whether the one-time popup already ran its course (persisted; About card ignores this) */
  @Trace done: boolean = false;
  private firstSeenMs: number = 0;
  private launches: number = 0;
  private loaded: boolean = false;
  private launchCounted: boolean = false;

  private load(): void {
    if (this.loaded) {
      return;
    }
    const p = Store.get().prefs;
    if (p === null) {
      return;
    }
    this.loaded = true;
    this.done = p.bool(K_DONE, false);
    this.firstSeenMs = p.num(K_FIRST_SEEN, 0);
    this.launches = p.num(K_LAUNCHES, 0);
    logI('loaded, done=' + this.done + ' launches=' + this.launches);
  }

  /**
   * Record this launch (once per process): stamps the first-seen time on the very
   * first launch after install/upgrade and bumps the launch counter. Returns whether
   * the one-time popup is due now (3 days + 3 launches, never on first launch).
   */
  noteLaunchAndCheckDue(): boolean {
    this.load();
    const p = Store.get().prefs;
    if (p === null) {
      return false;
    }
    if (!this.launchCounted) {
      this.launchCounted = true;
      if (this.firstSeenMs <= 0) {
        this.firstSeenMs = Date.now();
        p.put(K_FIRST_SEEN, this.firstSeenMs);
      }
      this.launches += 1;
      p.put(K_LAUNCHES, this.launches);
    }
    const due = promoDue(this.firstSeenMs, this.launches, this.done, Date.now());
    logI('launch ' + this.launches + ', due=' + due);
    return due;
  }

  /** Popup closed or any button tapped: never show it again (About entry stays). */
  markDone(): void {
    this.done = true;
    const p = Store.get().prefs;
    if (p !== null) {
      p.put(K_DONE, true);
    }
    logI('popup done, never again');
  }

  /**
   * Opens the MimiSSH AppGallery detail page. UIAbilityContext.openLink first (the recommended
   * link entry, same as ReviewPrompt.openListing); if that fails, open the official website
   * instead (openLink, then startAbility(viewData)); PROMO_OPEN_FAILED only when all fail.
   */
  static async open(ctx: common.UIAbilityContext | null): Promise<number> {
    if (ctx === null) {
      logI('open: no context');
      return PROMO_OPEN_FAILED;
    }
    try {
      await ctx.openLink(MIMISSH_STORE_URL);
      logI('openLink store ok: ' + MIMISSH_STORE_URL);
      return PROMO_OPEN_STORE;
    } catch (e) {
      const err = e as BusinessError;
      logI('openLink store failed (' + err.code + '), fallback website');
    }
    try {
      await ctx.openLink(MIMISSH_WEB_URL);
      logI('openLink website ok: ' + MIMISSH_WEB_URL);
      return PROMO_OPEN_WEB;
    } catch (e) {
      const err = e as BusinessError;
      logI('openLink website failed (' + err.code + '), fallback startAbility');
    }
    try {
      await ctx.startAbility({
        action: 'ohos.want.action.viewData',
        entities: ['entity.system.browsable'],
        uri: MIMISSH_WEB_URL
      });
      logI('startAbility website ok');
      return PROMO_OPEN_WEB;
    } catch (e) {
      const err = e as BusinessError;
      logI('open failed (' + err.code + '): ' + err.message);
      return PROMO_OPEN_FAILED;
    }
  }
}
