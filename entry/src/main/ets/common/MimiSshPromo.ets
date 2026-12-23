/**
 * Cross-promotion for MimiSSH (1.5.10): the same developer's SSH terminal.
 *
 * Two entry points share this state: a dismissible invite card at the top of the Overview
 * (clash and honk) and a permanent card in Settings > About. Dismissing the overview card
 * is remembered in the local Preferences (key mimissh.inviteDismissed) and it never comes
 * back; the About card always stays. No data is collected and no permission is added: the
 * only outward action is opening a link the user tapped (AppGallery detail page of
 * com.catssh.zhisibi first, the official website as fallback), the same openLink pattern
 * the 1.3.0 review prompt already uses for this app's own listing.
 */
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { Store } from './Store';

/** AppGallery detail page of MimiSSH (bundleName com.catssh.zhisibi) */
export const MIMISSH_STORE_URL: string = 'https://appgallery.huawei.com/app/detail?id=com.catssh.zhisibi';
/** Official website fallback when the store link cannot be opened */
export const MIMISSH_WEB_URL: string = 'https://aimm.886423.xyz/mimissh/';

const K_DISMISSED: string = 'mimissh.inviteDismissed';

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

  /** Whether the user closed the overview invite card (persisted; the About card ignores this) */
  @Trace dismissed: boolean = false;

  private loaded: boolean = false;

  private load(): void {
    if (this.loaded) {
      return;
    }
    const p = Store.get().prefs;
    if (p === null) {
      return;
    }
    this.loaded = true;
    this.dismissed = p.bool(K_DISMISSED, false);
    logI('loaded, dismissed=' + this.dismissed);
  }

  /** Close the overview invite card for good (the permanent About entry stays). */
  dismiss(): void {
    this.dismissed = true;
    const p = Store.get().prefs;
    if (p !== null) {
      p.put(K_DISMISSED, true);
    }
    logI('overview invite dismissed');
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
