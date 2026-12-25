import { Store } from '../common/Store';
import { CrashLog } from '../common/CrashLog';
import { OverviewView } from '../views/OverviewView';
import { ProxiesView } from '../views/ProxiesView';
import { ConnectionsView } from '../views/ConnectionsView';
import { LogsView } from '../views/LogsView';
import { HonkOverviewView } from '../views/HonkOverviewView';
import { HonkPolicyView } from '../views/HonkPolicyView';
import { RulesView } from '../views/RulesView';
import { SettingsView, CrashDetail } from '../views/SettingsView';
import { withAlpha } from '../common/Theme';
import { LegalView } from '../components/LegalView';
import { BackendForm } from '../components/BackendForm';
import { HonkRuleDialog } from '../components/HonkRuleDialog';
import { GlassGradient, PageBackdrop } from '../components/PageBackdrop';
import { I18N, t } from '../common/I18n';
import { Motion } from '../common/Motion';
import { MOTION_TAB } from '../common/MotionLogic';
import { BarBackdropMod, BarGlassMod, GLASS_LABEL_DARK, GLASS_LABEL_SHADOW_DARK, GLASS_LABEL_SHADOW_LIGHT,
  GlassRimMod, NavLightSense } from '../common/NavLight';
import { ReviewPrompt } from '../common/ReviewPrompt';
import { ReviewCard } from '../components/ReviewCard';
import { MimiSshPromo } from '../common/MimiSshPromo';
import { MimiSshPromoSheet } from '../components/MimiSshPromoSheet';
import { RAIL_W, contentWidth, isWide, shortcutAction } from '../common/WideLogic';

class TabDef {
  /** i18n key of the tab label */
  title: string = '';
  icon: Resource;

  constructor(title: string, icon: Resource) {
    this.title = title;
    this.icon = icon;
  }
}

const TABS: TabDef[] = [
  new TabDef('tab_overview', $r('sys.symbol.house')),
  new TabDef('tab_proxies', $r('sys.symbol.paperplane')),
  new TabDef('tab_conns', $r('sys.symbol.arrow_left_arrow_right')),
  new TabDef('tab_logs', $r('sys.symbol.doc_text')),
  new TabDef('tab_rules', $r('sys.symbol.list_bullet')),
  new TabDef('tab_settings', $r('sys.symbol.gearshape'))
];

/** Height of the expanded bottom bar */
const BAR_H: number = 64;
/** Diameter of the collapsed round button */
const DOT: number = 56;

@Entry
@ComponentV2
struct Index {
  private store: Store = Store.get();
  private review: ReviewPrompt = ReviewPrompt.get();
  private promo: MimiSshPromo = MimiSshPromo.get();
  @Local showPromo: boolean = false;
  private promoDue: boolean = false;
  /** 1.5.17: backend-address prompt shown at most once per launch */
  private backendPromptShown: boolean = false;
  @Local showBackendPrompt: boolean = false;
  @Local showCrash: boolean = false;
  @Local crashName: string = '';
  /** Light sweep position: -1 off the left edge, 1 off the right edge */
  @Local sweepPos: number = -1;
  @Local sweepShow: boolean = false;
  @Local barWidth: number = 360;
  /** Root width, for the bar <-> round button width animation */
  @Local rootW: number = 0;
  /** Root height, caps the backend editor dialog so it never overflows a short window */
  @Local rootH: number = 0;
  /** Measured backend form height; the editor dialog wraps it (capped, form scrolls) */
  @Local editorFormH: number = 0;
  /** Target page of a running page animation (-1 = none), so the bar highlight follows right away */
  @Local navTarget: number = -1;
  /** 1.5.11: page id under the mouse in the right rail (-1 = none) */
  @Local hoverPage: number = -1;
  private tabsCtl: TabsController = new TabsController();

  aboutToAppear(): void {
    // 1.3.0: gentle review prompt - evaluate once the main UI has settled (consent / no-backend states are
    // excluded inside consider(); a running connection attempt counts as busy and blocks the prompt)
    setTimeout(() => {
      this.review.consider(this.store.connState === 'connecting');
    }, 2500);
    // 1.5.16: one-time delayed recommendation popup (3 days + 3 launches, Overview only)
    this.promoDue = this.promo.noteLaunchAndCheckDue();
    setTimeout(() => {
      this.maybeShowPromo();
    }, 3000);
    if (this.store.crashPrompt) {
      setTimeout(() => {
        this.promptCrash();
      }, 600);
    }
    // 1.5.17: already consented but no backend yet -> land on Overview and prompt for the address
    setTimeout(() => {
      this.maybePromptBackend();
    }, 800);
  }

  /**
   * 1.5.17: after consent the app lands on the Overview page; when no backend is configured yet,
   * prompt once per launch to set the backend address. Configured users never see it; closing it
   * only silences this launch, the next launch prompts again while still unconfigured.
   */
  maybePromptBackend(): void {
    if (this.backendPromptShown || !this.store.privacyAgreed || this.store.backends.length > 0 ||
      this.store.tab !== 0) {
      return;
    }
    this.backendPromptShown = true;
    // 1.5.20: custom themed sheet instead of the system alert (which cannot follow the
    // app theme and showed as flat dark grey against a pink theme, boss photo)
    this.showBackendPrompt = true;
  }

  /** Bar distance from the bottom edge: close to the gesture indicator with ~8 vp gap */
  navBottom(): number {
    const b = this.store.safeBottom;
    return b > 0 ? Math.max(8, b - 6) : 10;
  }

  /** 1.5.11: tablet / PC wide layout (right rail instead of the bottom bar) */
  wide(): boolean {
    return isWide(this.rootW);
  }

  /** Content column width: capped and centred in wide layout, full width otherwise */
  contentW(): number {
    return this.rootW > 0 ? contentWidth(this.rootW) : 360;
  }

  /** Bottom padding of page i's content so the last item can scroll above the bar */
  bottomPad(i: number): number {
    if (this.wide()) {
      // No bottom bar in wide layout; only the failure banner floats over the content bottom
      return this.navBottom() + 16 + (this.store.connState === 'failed' && i !== 5 && i !== 0 ? 52 : 0);
    }
    return this.navBottom() + BAR_H + 16 + (this.store.connState === 'failed' && i !== 5 && i !== 0 ? 52 : 0);
  }

  /** 1.5.11: hardware keyboard shortcuts (Ctrl+1..6 tabs, Ctrl+Tab cycle, Ctrl+F search, Esc back) */
  onHwKey(ev: KeyEvent): void {
    // 1.5.22: Esc closes the backend editor dialog (same behaviour as the old sheet)
    if (ev.type === KeyType.Down && this.store.backendEditorOpen && ev.keyCode === 2070) {
      this.store.closeBackendEditor();
      ev.stopPropagation();
      return;
    }
    // 1.5.21: Esc closes the backend prompt dialog (shown precisely when no backend exists)
    if (ev.type === KeyType.Down && this.showBackendPrompt && ev.keyCode === 2070) {
      this.showBackendPrompt = false;
      ev.stopPropagation();
      return;
    }
    if (ev.type !== KeyType.Down || !this.store.privacyAgreed || this.store.backends.length === 0) {
      return;
    }
    const ctrl = ev.getModifierKeyState ? ev.getModifierKeyState(['Ctrl']) : false;
    const shift = ev.getModifierKeyState ? ev.getModifierKeyState(['Shift']) : false;
    const act = shortcutAction(ev.keyCode, ctrl, shift);
    if (act.length === 0) {
      return;
    }
    if (act === 'esc') {
      if (this.store.legalDoc.length > 0) {
        this.store.legalDoc = '';
        ev.stopPropagation();
      } else if (this.store.tab === 5 && this.store.settingsPage.length > 0) {
        this.store.settingsPage = '';
        ev.stopPropagation();
      }
      return;
    }
    ev.stopPropagation();
    if (act === 'search') {
      this.store.searchFocusTick++;
    } else if (act === 'next' || act === 'prev') {
      const n = this.visPages().length;
      const cur = this.selPos();
      this.selectTab((cur + (act === 'next' ? 1 : n - 1)) % n);
    } else {
      this.selectTab(parseInt(act.substring(3)));
    }
  }

  /**
   * 1.5.9: Store.tab always holds a page id (0 overview, 1 proxies/policy, 2 connections,
   * 3 logs, 4 rules, 5 settings), but bar/Tabs positions are per backend kind: honk backends
   * have no page at slot 3 (their tools page was removed; slot 3 is the clash logs page),
   * so honk shows five tabs. Positions translate through this list.
   */
  visPages(): number[] {
    return this.store.activeIsHonk() ? [0, 1, 2, 4, 5] : [0, 1, 2, 3, 4, 5];
  }

  /** Bar/Tabs position of a page id (0 when the page is not visible in this mode) */
  visPos(page: number): number {
    const v = this.visPages();
    const i = v.indexOf(page);
    return i >= 0 ? i : 0;
  }

  /** Page id at a bar/Tabs position (clamped into range) */
  pageAt(pos: number): number {
    const v = this.visPages();
    if (pos < 0) {
      return v[0];
    }
    if (pos >= v.length) {
      return v[v.length - 1];
    }
    return v[pos];
  }

  /** Highlighted bar position: the target position while a page animation runs */
  selPos(): number {
    return this.navTarget >= 0 ? this.navTarget : this.visPos(this.store.tab);
  }

  /** Page the bar currently points at (collapsed-bar icon) */
  selPage(): number {
    return this.navTarget >= 0 ? this.pageAt(this.navTarget) : this.store.tab;
  }

  /** Tab label for a page: 1.5.9 honk renames the proxies tab via honk_routing (clash keeps tab_proxies) */
  tabLabel(page: number): string {
    if (page === 1 && this.store.activeIsHonk()) {
      return t('honk_routing');
    }
    return t(TABS[page].title);
  }

  /** Tab tapped (bar position): animate to that page (position and Store.tab are synced back through Tabs.onChange) */
  selectTab(pos: number): void {
    if (pos < 0 || pos >= this.visPages().length) {
      return;
    }
    if (this.pageAt(pos) === this.store.tab && this.navTarget < 0) {
      return;
    }
    this.navTarget = pos;
    try {
      this.tabsCtl.changeIndex(pos);
    } catch (e) {
      // ignore
    }
    // Fallback: if onChange never fires (e.g. controller not bound yet), write Store.tab; the Tabs index follows
    setTimeout(() => {
      if (this.store.tab !== this.pageAt(pos) && this.navTarget === pos) {
        this.store.tab = this.pageAt(pos);
        this.navTarget = -1;
      }
    }, 650);
  }

  /** Tabs page changed (tap or swipe); i is a bar position, Store.tab stores the page id */
  onPageChanged(i: number): void {
    this.navTarget = -1;
    const page = this.pageAt(i);
    if (this.store.tab !== page) {
      this.store.tab = page;
      this.sweep();
    }
    // Swiping to another page expands an auto-hidden bar again
    this.store.expandNav();
    this.maybeShowPromo();
  }

  /** 1.5.16: show the one-time recommendation popup only on the Overview page */
  maybeShowPromo(): void {
    if (this.promoDue && !this.showPromo && this.store.tab === 0 && this.store.privacyAgreed &&
      this.store.backends.length > 0) {
      this.showPromo = true;
    }
  }

  @Builder
  promoSheet() {
    MimiSshPromoSheet({
      onClose: () => {
        this.showPromo = false;
      }
    })
  }

  /**
   * 1.5.21: centred wrap-content dialog instead of a bindSheet. The sheet's fixed
   * height left a large blank area under the content on tablet (boss photo);
   * an in-tree overlay sizes to its content and centres vertically, themed
   * like the rest of the app. Mask tap / Esc closes (this launch only).
   */
  @Builder
  backendPromptDialog() {
    Stack({ alignContent: Alignment.Center }) {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('rgba(0,0,0,0.35)')
        .onClick(() => {
          this.showBackendPrompt = false;
        })
      Column({ space: 12 }) {
        Text(t('setup_prompt_title'))
          .fontSize(20)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.store.palette().text)
          .width('100%')
        Text(t('setup_prompt_msg'))
          .fontSize(15)
          .lineHeight(22)
          .fontColor(this.store.palette().subtle)
          .width('100%')
        Row({ space: 8 }) {
          Button(t('setup_prompt_later'), { type: ButtonType.Capsule })
            .layoutWeight(1)
            .height(44)
            .fontColor(this.store.palette().text)
            .backgroundColor(this.store.palette().chip)
            .onClick(() => {
              this.showBackendPrompt = false;
            })
          Button(t('setup_prompt_go'), { type: ButtonType.Capsule })
            .layoutWeight(1)
            .height(44)
            .fontColor(this.store.palette().onPrimary)
            .backgroundColor(this.store.palette().primary)
            .onClick(() => {
              this.showBackendPrompt = false;
              this.store.openAddBackend();
            })
        }
        .width('100%')
        .margin({ top: 4 })
      }
      .width(this.wide() ? 480 : '92%')
      .alignItems(HorizontalAlign.Start)
      .padding(20)
      .backgroundColor(this.store.palette().sheet)
      .borderRadius(24)
      .shadow({ radius: 24, color: 'rgba(0,0,0,0.25)', offsetY: 8 })
      .onClick(() => {
        // consume taps so they do not reach the mask
      })
    }
    .width('100%')
    .height('100%')
  }

  /** Scroll viewport height for the editor form: wraps the measured form, capped to the window */
  editorScrollH(): number {
    const cap = this.rootH > 0 ? Math.max(240, this.rootH * 0.92 - 96) : 560;
    const want = this.editorFormH > 0 ? this.editorFormH : (this.wide() ? 420 : 560);
    return Math.min(want, cap);
  }

  /**
   * 1.5.22: Add/Edit backend as a centred wrap-content dialog (same pattern as the
   * 1.5.21 backend-address prompt). The old bindSheet was 92% of the window height
   * (LARGE on phones), leaving a large blank area under the form on tablet
   * landscape (boss photo). Wide windows keep the 620vp two-column form, narrow
   * windows the single column at 92% width; height wraps the form and only
   * scrolls when the window is too short. The overlay is page layout, so the
   * default keyboard avoidance (page moves up) keeps the focused field visible.
   * Mask tap / Esc / back / cancel close, saving closes via onSaved.
   */
  @Builder
  backendEditorDialog() {
    Stack({ alignContent: Alignment.Center }) {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('rgba(0,0,0,0.35)')
        .onClick(() => {
          this.store.closeBackendEditor();
        })
      Column() {
        Text(this.store.backendEditorNew ? t('add_backend') : t('edit_backend'))
          .fontSize(20)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.store.palette().text)
          .margin({ bottom: 12 })
        Scroll() {
          Column() {
            ForEach([this.store.backendEditorGen], (g: number) => {
              BackendForm({
                initial: this.store.backendEditorTarget,
                showCancel: true,
                wide: this.wide(),
                onSaved: () => {
                  this.store.closeBackendEditor();
                },
                onCancel: () => {
                  this.store.closeBackendEditor();
                }
              })
            }, (g: number) => 'editor_' + g)
          }
          .width('100%')
          .onAreaChange((o: Area, n: Area) => {
            const h = Number(n.height);
            if (h > 0 && Math.abs(h - this.editorFormH) > 1) {
              this.editorFormH = h;
            }
          })
        }
        .width('100%')
        .height(this.editorScrollH())
        .align(Alignment.Top)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: true })
      }
      .width(this.wide() ? 620 : '92%')
      .alignItems(HorizontalAlign.Start)
      .padding(this.wide() ? 24 : 18)
      .backgroundColor(this.store.palette().sheet)
      .borderRadius(24)
      .shadow({ radius: 24, color: 'rgba(0,0,0,0.25)', offsetY: 8 })
      .onClick(() => {
        // consume taps so they do not reach the mask
      })
    }
    .width('100%')
    .height('100%')
  }

  collapsed(): boolean {
    // 1.3.0: with the nav bar immersive light sense on, the bar never collapses (MimiSSH rule)
    return !this.store.navLight && this.store.autoHideNav && this.store.navCollapsed;
  }

  onBackPress(): boolean | void {
    if (this.store.backendEditorOpen) {
      this.store.closeBackendEditor();
      return true;
    }
    if (this.store.legalDoc.length > 0) {
      this.store.legalDoc = '';
      return true;
    }
    if (this.collapsed()) {
      this.store.expandNav();
    }
    if (this.store.tab === 5 && this.store.settingsPage.length > 0) {
      this.store.settingsPage = '';
      return true;
    }
    return false;
  }

  /** One light sweep across the bar (one-shot; the layer is removed afterwards) */
  sweep(): void {
    if (!this.store.lightOn || !this.store.lightSweep) {
      return;
    }
    this.sweepShow = true;
    this.sweepPos = -1;
    this.getUIContext().animateTo({
      duration: 900,
      curve: Curve.EaseInOut,
      onFinish: () => {
        this.sweepShow = false;
        this.sweepPos = -1;
      }
    }, () => {
      this.sweepPos = 1;
    });
  }

  /** With glass on and no wallpaper, draw a soft accent gradient so the blur and light are visible */
  @Builder
  glassBackdrop() {
    GlassGradient()
  }

  promptCrash(): void {
    this.getUIContext().showAlertDialog({
      title: t('crash_prompt_title'),
      message: t('crash_prompt_msg'),
      autoCancel: true,
      primaryButton: {
        value: t('ignore'),
        action: () => {
          CrashLog.markSeen();
          this.store.crashPrompt = false;
        }
      },
      secondaryButton: {
        value: t('view_log'),
        action: () => {
          CrashLog.markSeen();
          this.store.crashPrompt = false;
          const l = CrashLog.list();
          if (l.length > 0) {
            this.crashName = l[0];
            this.showCrash = true;
          }
        }
      },
      cancel: () => {
        CrashLog.markSeen();
        this.store.crashPrompt = false;
      }
    });
  }

  @Builder
  crashSheet() {
    CrashDetail({
      name: this.crashName, onClose: () => {
        this.showCrash = false;
      }
    })
  }

  /** First launch: no network requests before consent; declining exits the app */
  @Builder
  consentScreen() {
    // 1.2.3: own opaque backdrop. After a withdrawn consent the backends (and a wallpaper) remain, and the root then
    // only drew black under the transparent page color
    Stack() {
      PageBackdrop()
    Column() {
      Scroll() {
        Column() {
          Image($r('app.media.layered_image')).width(72).height(72).borderRadius(18)
          Text(t('consent_welcome'))
            .fontSize(24)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.store.palette().text)
            .margin({ top: 16 })
          Text(t('consent_intro'))
            .fontSize(14)
            .lineHeight(22)
            .fontColor(this.store.palette().subtle)
            .margin({ top: 10 })
          // 1.4.17 (on-market risk control): first-run statement of what the app is and is not,
          // shown prominently at the top of the consent screen, before the policy links and the
          // Agree button. Same text also closes section 1 of the user agreement.
          Column() {
            Text(t('consent_decl_1'))
              .fontSize(14).lineHeight(22).fontWeight(FontWeight.Medium)
              .fontColor(this.store.palette().text)
            Text(t('consent_decl_2'))
              .fontSize(14).lineHeight(22).fontWeight(FontWeight.Medium)
              .fontColor(this.store.palette().text)
              .margin({ top: 4 })
            Text(t('consent_decl_3'))
              .fontSize(14).lineHeight(22).fontWeight(FontWeight.Medium)
              .fontColor(this.store.palette().text)
              .margin({ top: 4 })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .margin({ top: 16 })
          .padding(16)
          .borderRadius(16)
          .backgroundColor(this.store.palette().chip)
          .border({ width: 1, color: this.store.palette().warn })
          Column() {
            this.consentPoint(t('consent_p1'))
            this.consentPoint(t('consent_p2'))
            this.consentPoint(t('consent_p3'))
            this.consentPoint(t('consent_p4'))
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .margin({ top: 16 })
          .padding(16)
          .borderRadius(16)
          .backgroundColor(this.store.palette().chip)

          Text() {
            Span(t('consent_read'))
            Span(t('privacy_policy_q'))
              .fontColor(this.store.palette().accent)
              .onClick(() => {
                this.store.legalDoc = 'privacy';
              })
            Span(t('consent_and'))
            Span(t('user_agreement_q'))
              .fontColor(this.store.palette().accent)
              .onClick(() => {
                this.store.legalDoc = 'agreement';
              })
            Span(t('consent_tail'))
          }
          .fontSize(14)
          .lineHeight(22)
          .fontColor(this.store.palette().text)
          .margin({ top: 16 })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .padding({ left: 24, right: 24, top: this.store.safeTop + 40, bottom: 16 })
      }
      .layoutWeight(1)
      .width('100%')
      .align(Alignment.Top)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: true })

      Row() {
        Button(t('disagree'), { type: ButtonType.Capsule })
          .layoutWeight(1)
          .height(44)
          .fontColor(this.store.palette().text)
          .backgroundColor(this.store.palette().chip)
          .onClick(() => {
            this.store.declinePrivacy();
          })
        Blank().width(12)
        Button(t('agree'), { type: ButtonType.Capsule })
          .layoutWeight(1)
          .height(44)
          .fontColor(this.store.palette().onPrimary)
          .backgroundColor(this.store.palette().primary)
          .onClick(() => {
            this.store.agreePrivacy();
            this.store.tab = 0;
            setTimeout(() => {
              this.maybePromptBackend();
            }, 600);
          })
      }
      .width('100%')
      .padding({ left: 24, right: 24, top: 8, bottom: this.store.safeBottom + 16 })
    }
    .width('100%')
    .height('100%')
    .constraintSize({ maxWidth: 760 })
    }
    .width('100%')
    .height('100%')
    .align(Alignment.Center)
  }

  @Builder
  consentPoint(t: string) {
    Row() {
      Text('•').fontSize(14).fontColor(this.store.palette().accentUi).width(14)
      Text(t).fontSize(14).lineHeight(22).fontColor(this.store.palette().text).layoutWeight(1)
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
    .margin({ top: 2, bottom: 2 })
  }

  /**
   * Tab row shared by both bar looks. 1.3.0 light-sense look (MimiSSH 1.5.7): no pill behind the selected
   * tab - it only takes the accent colour; idle labels are white on the glass in the dark theme.
   */
  /** 1.3.6: soft halo behind the glass-bar icons / labels so they stay legible over bright content behind the glass */
  labelHalo(): ShadowOptions {
    const d = this.store.isDark();
    return { radius: d ? 6 : 5, color: d ? GLASS_LABEL_SHADOW_DARK : GLASS_LABEL_SHADOW_LIGHT, offsetX: 0, offsetY: d ? 1 : 0 };
  }

  /** Halo for the bar labels, or a zero shadow for the plain bar (method call: @Builder bodies take no statements) */
  barHalo(lightOn: boolean): ShadowOptions {
    if (!lightOn) {
      return { radius: 0, color: Color.Transparent, offsetX: 0, offsetY: 0 };
    }
    return this.labelHalo();
  }

  @Builder
  barTabs(lightOn: boolean) {
    Row() {
      ForEach(this.visPages(), (page: number) => {
        Column() {
          SymbolGlyph(TABS[page].icon).fontSize(22)
            .fontColor([this.visPos(page) === this.selPos() ? this.store.palette().accentUi :
              (lightOn && this.store.isDark() ? GLASS_LABEL_DARK : this.store.palette().text)])
            .symbolShadow(this.barHalo(lightOn))
          Text(this.tabLabel(page))
            .fontSize(11)
            .maxFontSize(11)
            .minFontSize(8)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .fontColor(this.visPos(page) === this.selPos() ? this.store.palette().accent :
              (lightOn && this.store.isDark() ? GLASS_LABEL_DARK : this.store.palette().text))
            .fontWeight(this.visPos(page) === this.selPos() ? FontWeight.Bold : FontWeight.Normal)
            .textShadow(this.barHalo(lightOn))
            .margin({ top: 2 })
        }
        .layoutWeight(1)
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .borderRadius(34)
        .backgroundColor(this.visPos(page) === this.selPos() && !lightOn ? this.store.palette().accentSoft : Color.Transparent)
        .onClick(() => {
          this.selectTab(this.visPos(page));
        })
      }, (page: number) => 'tab-' + page)
    }
    .width(this.rootW > 0 ? this.rootW - 28 : '100%')
    .height('100%')
    .padding(6)
    .transition(Motion.fade())
  }

  /**
   * Floating bottom bar.
   * 1.1.6 fix for "bar buttons don't respond":
   *  - The bar's outer container is a full-width HitTestMode.Transparent Column over the full-screen page; Transparent lets
   *    touches also hit the page below (List/Scroll drags, card onClick, ...), so tab taps competed with them
   *    and were often swallowed on real devices. The bar now uses HitTestMode.BLOCK_HIERARCHY: touches on it go only to it.
   *  - Removed the outer Stack onClick that competed with the tabs (the round button handles its own tap).
   *  - The sweep layer is no longer an .overlay(); it is the bar's top child with HitTestMode.None.
   * 1.3.0: keyed by the nav bar immersive light switch so toggling it rebuilds the bar (a system material set by a
   * modifier is not reset when the modifier stops setting it - same trick as MimiSSH).
   */
  @Builder
  bottomBar() {
    ForEach([this.store.navLight], (lightOn: boolean) => {
      if (lightOn) {
        this.barLightBody()
      } else {
        this.barPlainBody()
      }
    }, (lightOn: boolean) => 'barlight-' + lightOn)
  }

  /** 1.3.0 light-sense bar: system immersive material / heavy blur surface + refraction rim + hairline rim + tabs */
  @Builder
  barLightBody() {
    Stack({ alignContent: Alignment.Center }) {
      if (NavLightSense.material()) {
        Row()
          .width('100%')
          .height('100%')
          .borderRadius(40)
          .attributeModifier(new BarBackdropMod(this.store.isDark(), this.store.navBarLook(false).fallbackBlurPx))
          .hitTestBehavior(HitTestMode.None)
      }
      Row()
        .width('100%')
        .height('100%')
        .borderRadius(40)
        .attributeModifier(new BarGlassMod(this.store.navBarLook(false)))
      Column() {
        Row()
          .width('100%')
          .height('100%')
          .borderRadius(38.5)
          .attributeModifier(new GlassRimMod(this.store.isDark(), 1))
      }
      .width('100%')
      .height('100%')
      .padding(1.5)
      .hitTestBehavior(HitTestMode.None)
      Row()
        .width('100%')
        .height('100%')
        .borderRadius(40)
        .attributeModifier(new GlassRimMod(this.store.isDark(), 0))
        .hitTestBehavior(HitTestMode.None)
      this.barTabs(true)
      if (this.sweepShow) {
        this.sweepLayer()
      }
    }
    .width(this.rootW > 0 ? this.rootW - 28 : '100%')
    .height(BAR_H)
    .hitTestBehavior(HitTestMode.BLOCK_HIERARCHY)
    .transition(Motion.fade())
    .onAreaChange((o: Area, n: Area) => {
      this.barWidth = Number(n.width);
    })
  }

  /** Pre-1.3.0 bar (light sense off): Store.glass('bar') surface, collapses into the round button */
  @Builder
  barPlainBody() {
    Stack() {
      Stack({ alignContent: Alignment.Center }) {
        if (this.collapsed()) {
          // Collapsed: round glass button at the bottom left with the current page icon; tap to expand
          Stack() {
            SymbolGlyph(TABS[this.selPage()].icon)
              .fontSize(24)
              .fontColor([this.store.palette().accentUi])
          }
          .width(DOT)
          .height(DOT)
          .onClick(() => {
            this.store.expandNav();
          })
          .transition(Motion.on() ?
            TransitionEffect.OPACITY.combine(TransitionEffect.scale({ x: 0.6, y: 0.6 })).animation(Motion.anim()) :
            TransitionEffect.IDENTITY)
        } else {
          this.barTabs(false)
        }

        if (this.sweepShow) {
          this.sweepLayer()
        }
      }
      .width('100%')
      .height('100%')
      .borderRadius(this.collapsed() ? DOT / 2 : 40)
      .clip(true)
    }
    .width(this.collapsed() ? DOT : (this.rootW > 0 ? this.rootW - 28 : '100%'))
    .height(this.collapsed() ? DOT : BAR_H)
    .borderRadius(this.collapsed() ? DOT / 2 : 40)
    .attributeModifier(this.store.glass('bar'))
    .hitTestBehavior(HitTestMode.BLOCK_HIERARCHY)
    .onAreaChange((o: Area, n: Area) => {
      this.barWidth = Number(n.width);
    })
  }

  /**
   * 1.5.11: wide-layout right navigation rail (tablet / PC). Same pages, labels and
   * selection logic as the bottom bar; hover highlight for the mouse.
   */
  @Builder
  rightRail() {
    Column() {
      Image($r('app.media.layered_image')).width(40).height(40).borderRadius(10)
        .margin({ bottom: 18 })
      ForEach(this.visPages(), (page: number) => {
        Column() {
          SymbolGlyph(TABS[page].icon).fontSize(23)
            .fontColor([this.visPos(page) === this.selPos() ? this.store.palette().accentUi :
              this.store.palette().text])
          Text(this.tabLabel(page))
            .fontSize(12)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .fontColor(this.visPos(page) === this.selPos() ? this.store.palette().accent :
              this.store.palette().text)
            .fontWeight(this.visPos(page) === this.selPos() ? FontWeight.Bold : FontWeight.Normal)
            .margin({ top: 3 })
        }
        .width(76)
        .height(62)
        .justifyContent(FlexAlign.Center)
        .borderRadius(16)
        .backgroundColor(this.visPos(page) === this.selPos() ? this.store.palette().accentSoft :
          (this.hoverPage === page ? this.store.palette().chip : Color.Transparent))
        .margin({ bottom: 6 })
        .onHover((isHover: boolean) => {
          this.hoverPage = isHover ? page : -1;
        })
        .onClick(() => {
          this.selectTab(this.visPos(page));
        })
      }, (page: number) => 'rail-' + page)
      Blank()
    }
    .width(RAIL_W)
    .height('100%')
    .alignItems(HorizontalAlign.Center)
    .padding({ top: this.store.safeTop + 16, bottom: this.store.safeBottom + 16, left: 10, right: 10 })
    .backgroundColor(this.store.palette().card)
    .border({ width: { left: 1 }, color: this.store.palette().outlineVariant })
    .hitTestBehavior(HitTestMode.BLOCK_HIERARCHY)
  }

  /** Backend connection failure banner (floats above the bar) */
  @Builder
  failBanner() {
    Row() {
      SymbolGlyph($r('sys.symbol.exclamationmark')).fontSize(18).fontColor([this.store.palette().bad])
      Text(this.store.connRetryInSec > 0 ?
        t('conn_banner_failed') + ' · ' + t('conn_auto_retry_in', this.store.connRetryInSec) :
        t('conn_banner_failed'))
        .fontSize(13)
        .fontColor(this.store.palette().bad)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
        .margin({ left: 8 })
      Text(t('retry'))
        .fontSize(14)
        .maxLines(1)
        .fontColor(this.store.palette().text)
        .padding({ left: 10, right: 6, top: 4, bottom: 4 })
        .onClick(() => {
          this.store.retry();
        })
      Text(t('conn_switch_backend'))
        .fontSize(14)
        .maxLines(1)
        .fontColor(this.store.palette().accent)
        .padding({ left: 6, right: 10, top: 4, bottom: 4 })
        .onClick(() => {
          this.store.openBackendSettings();
        })
    }
    .width('100%')
    .height(44)
    .padding({ left: 14, right: 8 })
    .borderRadius(22)
    .backgroundColor(withAlpha(this.store.isDark() ? '#3A1F22' : '#FDECEC', 0.94))
    .backgroundEffect({ radius: 40 })
    .margin({ bottom: 8 })
    .hitTestBehavior(HitTestMode.BLOCK_HIERARCHY)
    .transition(Motion.pop())
    .onClick(() => {
      this.store.openBackendSettings();
    })
  }

  /** Sweep layer: decoration only, no hit testing */
  @Builder
  sweepLayer() {
    if (this.sweepShow) {
      Stack() {
        Row()
          .width('45%')
          .height('100%')
          .linearGradient({
            angle: 100,
            colors: [['#00FFFFFF', 0],
              [withAlpha('#FFFFFF', (this.store.isDark() ? 0.22 : 0.55) * this.store.lightIntensity), 0.5],
              ['#00FFFFFF', 1]]
          })
          .translate({ x: this.sweepPos * this.barWidth * 0.75 })
      }
      .width('100%')
      .height('100%')
      .borderRadius(40)
      .clip(true)
      .hitTestBehavior(HitTestMode.None)
    }
  }

  /** Everything on screen. Re-created when the UI language changes so every string switches at once. */
  @Builder
  rootContent() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor(this.store.isBlack() ? '#000000' :
          (this.store.wallpaperPath.length > 0 && this.store.backends.length > 0 ? '#000000' :
            (this.store.isDark() ? '#111316' : '#F4F4F6')))
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
      if (this.store.glassOn && !this.store.isBlack() && (this.store.wallpaperPath.length === 0 || this.store.backends.length === 0)) {
        this.glassBackdrop()
      }
      if (!this.store.privacyAgreed) {
        this.consentScreen()
      } else {
        // 1.5.17: consent lands on the main UI (Overview, tab 0) even with no backend configured;
        // maybePromptBackend() then guides the user to set the backend address
        if (this.store.wallpaperPath.length > 0 && !this.store.isBlack()) {
          Image(this.store.wallpaperSrc())
            .width('100%')
            .height('100%')
            .objectFit(ImageFit.Cover)
            .blur(this.store.wallpaperBlur)
            .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
          if (this.store.wallpaperDim > 0) {
            Column()
              .width('100%')
              .height('100%')
              .backgroundColor('rgba(0,0,0,' + this.store.wallpaperDim + ')')
              .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
          }
        }

        // 1.5.11: wide layout (tablet / PC) puts navigation in a right rail and caps the
        // content column width (centred); narrow windows keep the floating bottom bar.
        Row() {
        Stack({ alignContent: Alignment.Bottom }) {
        // 1.1.6: Tabs (own tab bar hidden) hold the pages and support swiping; pages keep their state.
        // 1.5.9: the Tabs index is a bar position, Store.tab the page id (see visPages): tapping the
        // bar -> changeIndex animation; swiping -> onChange translates the position back to a page id.
        // Horizontal scrolls (e.g. crash log), sliders etc. inside a page win over the Tabs swipe.
        Tabs({ index: this.visPos(this.store.tab), controller: this.tabsCtl }) {
          TabContent() {
            if (this.store.activeIsHonk()) {
              HonkOverviewView({ bottomPad: this.bottomPad(0) })
            } else {
              OverviewView({ bottomPad: this.bottomPad(0) })
            }
          }

          TabContent() {
            if (this.store.activeIsHonk()) {
              HonkPolicyView({ bottomPad: this.bottomPad(1) })
            } else {
              ProxiesView({ bottomPad: this.bottomPad(1) })
            }
          }

          TabContent() {
            ConnectionsView({ bottomPad: this.bottomPad(2) })
          }

          // 1.5.9: slot 3 exists for clash backends only — honk has no page there any more
          // (its tools page was removed), so the honk bar/Tabs run with five pages
          if (!this.store.activeIsHonk()) {
            TabContent() {
              LogsView({ bottomPad: this.bottomPad(3) })
            }
          }

          TabContent() {
            RulesView({ bottomPad: this.bottomPad(4) })
          }

          TabContent() {
            SettingsView({ bottomPad: this.bottomPad(5) })
          }
        }
        .width(this.contentW())
        .height('100%')
        .barHeight(0)
        .barMode(BarMode.Fixed)
        .scrollable(true)
        .animationDuration(Motion.ms(MOTION_TAB))
        // 1.2.2 (AppGallery self-check): bounce when swiping past the first (Overview) or last (Settings) page
        .edgeEffect(EdgeEffect.Spring)
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
        .onAnimationStart((index: number, targetIndex: number, event: TabsAnimationEvent) => {
          if (targetIndex !== index) {
            this.navTarget = targetIndex;
          }
        })
        .onAnimationEnd((index: number, event: TabsAnimationEvent) => {
          if (this.navTarget >= 0 && (this.navTarget !== index || this.store.tab === this.pageAt(index))) {
            this.navTarget = -1;
          }
        })
        .onChange((i: number) => {
          this.onPageChanged(i);
        })

        Column() {
          // 1.3.0: gentle review prompt soft card floats above the bar (non-blocking, see ReviewCard)
          if (this.review.showCard) {
            ReviewCard()
          }
          if (this.store.connState === 'failed' && this.store.tab !== 5 && this.store.tab !== 0) {
            this.failBanner()
          }
          if (!this.wide()) {
            this.bottomBar()
          }
        }
        .width(this.contentW())
        .alignItems(HorizontalAlign.Start)
        .padding({ left: 14, right: 14, bottom: this.navBottom() })
        .hitTestBehavior(HitTestMode.Transparent)
        }
        .layoutWeight(1)
        .height('100%')
        if (this.wide()) {
          this.rightRail()
        }
        }
        .width('100%')
        .height('100%')
      }

      if (this.store.legalDoc.length > 0) {
        LegalView({
          doc: this.store.legalDoc,
          onClose: () => {
            this.store.legalDoc = '';
          }
        })
      }
    }
    .width('100%')
    .height('100%')
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      // 1.2.0: keyed by the UI language; switching language rebuilds the tree (tab/sub-page live in Store and are kept)
      ForEach([I18N.lang], (lang: string) => {
        this.rootContent()
      }, (lang: string) => 'lang_' + lang)
      // 1.5.21: centred wrap-content backend prompt dialog (see backendPromptDialog)
      if (this.showBackendPrompt) {
        this.backendPromptDialog()
      }
      // 1.5.22: centred wrap-content Add/Edit backend dialog (see backendEditorDialog)
      if (this.store.backendEditorOpen) {
        this.backendEditorDialog()
      }
      // 1.5.25: honk new-rule dialog (connections + rules pages share it)
      if (this.store.ruleDialogOpen) {
        ForEach([this.store.ruleDialogGen], (g: number) => {
          HonkRuleDialog()
        }, (g: number) => 'rule_' + g)
      }
    }
    .width('100%')
    .height('100%')
    // Full-screen immersive: the root fills the whole window (incl. status bar and gesture area); pages pad by the avoid areas
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
    .onAreaChange((o: Area, n: Area) => {
      this.rootW = Number(n.width);
      this.rootH = Number(n.height);
      this.store.winW = this.rootW;
    })
    .focusable(true)
    .onKeyEvent((ev: KeyEvent) => {
      this.onHwKey(ev);
    })
    // 1.5.11: $$ two-way + onWillDismiss so mask click / Esc closes the sheet on tablet/PC
    .bindSheet($$this.showCrash, this.crashSheet(), {
      height: SheetSize.LARGE,
      dragBar: true,
      enableOutsideInteractive: false,
      backgroundColor: this.store.palette().sheet,
      blurStyle: this.store.sheetBlur(),
      onWillDismiss: (action: DismissSheetAction) => {
        action.dismiss();
      },
      onDisappear: () => {
        this.showCrash = false;
      }
    })
    // 1.5.16: one-time recommendation popup; mask tap / Esc also counts as closed forever
    .bindSheet($$this.showPromo, this.promoSheet(), {
      height: SheetSize.MEDIUM,
      dragBar: true,
      enableOutsideInteractive: false,
      backgroundColor: this.store.palette().sheet,
      blurStyle: this.store.sheetBlur(),
      onWillDismiss: (action: DismissSheetAction) => {
        this.promo.markDone();
        this.promoDue = false;
        action.dismiss();
      },
      onDisappear: () => {
        this.showPromo = false;
      }
    })
  }
}
