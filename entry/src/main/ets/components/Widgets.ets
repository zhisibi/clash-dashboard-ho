import { Store } from '../common/Store';
/** Shared UI components (Kotlin ui/Common.kt) */
import { Palette } from '../common/Theme';
import { Motion } from '../common/Motion';
import { t } from '../common/I18n';
import { connReasonKey } from '../common/ConnErrorLogic';

export function rgba(hex: string, alpha: number): string {
  let h = hex.startsWith('#') ? hex.substring(1) : hex;
  if (h.length === 8) {
    h = h.substring(2);
  }
  const r = parseInt(h.substring(0, 2), 16);
  const g = parseInt(h.substring(2, 4), 16);
  const b = parseInt(h.substring(4, 6), 16);
  return 'rgba(' + r + ',' + g + ',' + b + ',' + alpha + ')';
}

export function latencyColor(p: Palette, delay: number, low: number, medium: number): string {
  if (delay <= 0) {
    return p.subtle;
  }
  if (delay <= low) {
    return p.good;
  }
  if (delay <= medium) {
    return p.warn;
  }
  return p.bad;
}

@ComponentV2
export struct LatencyBadge {
  @Param pal: Palette = new Palette();
  @Param delay: number = 0;
  @Param low: number = 400;
  @Param medium: number = 800;
  @Param testing: boolean = false;
  @Event onTap: () => void = () => {
  };

  build() {
    Row() {
      if (this.testing) {
        LoadingProgress().width(16).height(16).color(this.pal.subtle)
      } else {
        Text(this.delay > 0 ? this.delay.toString() : (this.delay === 0 ? '-' : t('timeout')))
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(latencyColor(this.pal, this.delay, this.low, this.medium))
      }
    }
    .constraintSize({ minWidth: 40 })
    .height(24)
    .justifyContent(FlexAlign.Center)
    .padding({ left: 10, right: 10 })
    .borderRadius(12)
    .backgroundColor(this.pal.chip)
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.9 })
    .onClick(() => {
      this.onTap();
    })
  }
}

@ComponentV2
export struct SearchBox {
  private store: Store = Store.get();
  @Param pal: Palette = new Palette();
  @Param value: string = '';
  @Param placeholder: string = '';
  /** Compact size (for headers) */
  @Param dense: boolean = false;
  /** 1.5.11: page id this box belongs to; Ctrl+F focuses the current page's box (-1 = never) */
  @Param page: number = -1;
  @Event onChange: (v: string) => void = (v: string) => {
  };

  @Monitor('store.searchFocusTick')
  onSearchTick(): void {
    if (this.page >= 0 && this.store.tab === this.page && this.store.searchFocusTick > 0) {
      try {
        this.getUIContext().getFocusController().requestFocus('searchbox-' + this.page);
      } catch (e) {
        // focus is best-effort
      }
    }
  }

  build() {
    Row() {
      SymbolGlyph($r('sys.symbol.magnifyingglass')).fontSize(this.dense ? 16 : 18).fontColor([this.pal.subtle])
      TextInput({ text: this.value, placeholder: this.placeholder })
        .id('searchbox-' + this.page)
        .layoutWeight(1)
        .height(this.dense ? 30 : 40) // 1.5.14: dense search slimmer in title card
        .fontSize(this.dense ? 14 : 15)
        .fontColor(this.pal.text)
        .placeholderColor(this.pal.subtle)
        .caretColor(this.pal.accent)
        .backgroundColor(Color.Transparent)
        .padding({ left: 8, right: 4 })
        .onChange((v: string) => {
          this.onChange(v);
        })
      if (this.value.length > 0) {
        SymbolGlyph($r('sys.symbol.xmark')).fontSize(16).fontColor([this.pal.subtle])
          .onClick(() => {
            this.onChange('');
          })
      }
    }
    .height(this.dense ? 34 : 44)
    .padding({ left: this.dense ? 10 : 12, right: this.dense ? 10 : 12 })
    .borderRadius(this.dense ? 12 : 14)
    .attributeModifier(Store.get().glass('plain'))
    .border({ width: 1, color: this.pal.outlineVariant, radius: this.dense ? 12 : 14 })
  }
}

@ComponentV2
export struct RoundIconButton {
  @Param pal: Palette = new Palette();
  @Param icon: Resource = $r('sys.symbol.gearshape');
  @Param active: boolean = false;
  @Param tint: string = '';
  /** Compact size (for headers) */
  @Param dense: boolean = false;
  /** 1.2.6: work in progress (e.g. latency test): the icon gives way to a spinner until it ends */
  @Param busy: boolean = false;
  /**
   * 1.5.27: soft-accent style for card-end actions (honk ⊕ new-rule entry):
   * accentSoft disc + accentUi icon so it reads as a tappable button, not a
   * faint glyph floating in the text row. Non-dense size stays 44 vp.
   */
  @Param soft: boolean = false;
  /** 1.5.27: accessibility label (empty = none, as before) */
  @Param label: string = '';
  @Event onTap: () => void = () => {
  };

  build() {
    Stack() {
      if (this.busy) {
        LoadingProgress()
          .width(this.dense ? 22 : 26)
          .height(this.dense ? 22 : 26)
          .color(this.active ? this.pal.onPrimary : (this.soft ? this.pal.accentUi : this.pal.text))
      } else {
        SymbolGlyph(this.icon)
          .fontSize(this.dense ? 17 : (this.soft ? 22 : 20))
          .fontColor([this.tint.length > 0 ? this.tint :
            (this.active ? this.pal.onPrimary : (this.soft ? this.pal.accentUi : this.pal.text))])
      }
    }
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.88 })
    .width(this.dense ? 34 : 44)
    .height(this.dense ? 34 : 44)
    .borderRadius(this.dense ? 17 : 22)
    .backgroundColor(this.active ? this.pal.primary : (this.soft ? this.pal.accentSoft : this.pal.chip))
    .accessibilityText(this.label)
    .onClick(() => {
      this.onTap();
    })
  }
}

/**
 * 1.2.3: icon button for sheet headers. 48 vp touch target around a 40 vp chip circle. Sheets that put buttons on
 * the right of their header hide the system close (showClose: false) and draw SheetHeaderButton(xmark) instead, because
 * the system close sits over the header's top-right corner.
 */
@ComponentV2
export struct SheetHeaderButton {
  @Param pal: Palette = new Palette();
  @Param icon: Resource = $r('sys.symbol.xmark');
  @Param active: boolean = false;
  @Param label: string = '';
  /** 1.2.6: work in progress: spinner instead of the icon */
  @Param busy: boolean = false;
  @Event onTap: () => void = () => {
  };

  build() {
    Stack() {
      Stack() {
        if (this.busy) {
          LoadingProgress().width(24).height(24).color(this.active ? this.pal.onPrimary : this.pal.text)
        } else {
          SymbolGlyph(this.icon)
            .fontSize(19)
            .fontColor([this.active ? this.pal.onPrimary : this.pal.text])
        }
      }
      .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.88 })
      .width(40)
      .height(40)
      .borderRadius(20)
      .backgroundColor(this.active ? this.pal.primary : this.pal.chip)
    }
    .width(48)
    .height(48)
    .accessibilityText(this.label)
    .onClick(() => {
      this.onTap();
    })
  }
}

@ComponentV2
export struct SegTabs {
  @Param pal: Palette = new Palette();
  @Param items: string[] = [];
  @Param selected: number = 0;
  /** Compact size (for headers) */
  @Param dense: boolean = false;
  @Event onSelect: (i: number) => void = (i: number) => {
  };

  build() {
    Row() {
      ForEach(this.items, (s: string, i: number) => {
        Text(s)
          .fontSize(this.dense ? 13 : 15)
          .maxLines(1)
          .fontColor(i === this.selected ? this.pal.onPrimary : this.pal.subtle)
          .padding({
            left: this.dense ? 11 : 14, right: this.dense ? 11 : 14,
            top: this.dense ? 5 : 7, bottom: this.dense ? 5 : 7
          })
          .borderRadius(this.dense ? 9 : 11)
          .backgroundColor(i === this.selected ? this.pal.primary : Color.Transparent)
          .onClick(() => {
            this.onSelect(i);
          })
      }, (s: string, i: number) => i + '_' + s)
    }
    .padding(this.dense ? 3 : 4)
    .borderRadius(this.dense ? 12 : 14)
    .backgroundColor(this.pal.chip)
  }
}

@ComponentV2
export struct DropdownChip {
  @Param pal: Palette = new Palette();
  @Param label: string = '';
  @Param options: string[] = [];
  @Param chipWidth: Length = 'auto';
  /** Compact size (for headers) */
  @Param dense: boolean = false;
  @Event onSelect: (i: number) => void = (i: number) => {
  };

  menu(): MenuElement[] {
    const out: MenuElement[] = [];
    for (let i = 0; i < this.options.length; i++) {
      const idx = i;
      const el: MenuElement = {
        value: this.options[i],
        action: () => {
          this.onSelect(idx);
        }
      };
      out.push(el);
    }
    return out;
  }

  build() {
    Row() {
      Text(this.label)
        .fontSize(this.dense ? 14 : 15)
        .maxLines(1)
        .fontColor(this.pal.text)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .flexShrink(1)
      SymbolGlyph($r('sys.symbol.chevron_down')).fontSize(this.dense ? 12 : 14).fontColor([this.pal.subtle])
        .margin({ left: this.dense ? 4 : 6 })
    }
    .width(this.chipWidth)
    .height(this.dense ? 34 : 44)
    .padding({ left: this.dense ? 10 : 14, right: this.dense ? 8 : 12 })
    .justifyContent(FlexAlign.SpaceBetween)
    .borderRadius(this.dense ? 12 : 14)
    .attributeModifier(Store.get().glass('plain'))
    .border({ width: 1, color: this.pal.outlineVariant, radius: this.dense ? 12 : 14 })
    .bindMenu(this.menu())
  }
}

@ComponentV2
export struct Tag {
  @Param pal: Palette = new Palette();
  @Param text: string = '';
  @Param color: string = '';

  build() {
    Text(this.text)
      .fontSize(11)
      .maxLines(1)
      // 1.2.3: ends in an ellipsis when the caller lets it shrink (.flexShrink(1)) in a Row that is too narrow
      .textOverflow({ overflow: TextOverflow.Ellipsis })
      .fontColor(this.color.length > 0 ? this.color : this.pal.subtle)
      .padding({ left: 6, right: 6, top: 1, bottom: 1 })
      .borderRadius(6)
      .backgroundColor(this.pal.chip)
  }
}

@ComponentV2
export struct SectionTitle {
  @Param pal: Palette = new Palette();
  @Param text: string = '';

  build() {
    Text(this.text)
      .fontSize(14)
      .fontWeight(FontWeight.Medium)
      .fontColor(this.pal.subtle)
      .padding({ left: 6, top: 18, bottom: 8 })
      .width('100%')
  }
}

@ComponentV2
export struct EmptyCard {
  @Param pal: Palette = new Palette();
  @Param text: string = '';

  build() {
    Column() {
      Text(this.text).fontSize(16).fontColor(this.pal.text)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(18)
    .borderRadius(18)
    .attributeModifier(Store.get().glass('card'))
    // 1.3.0: empty / state cards rise in with the global motion
    .transition(Motion.rise())
  }
}

/**
 * 1.5.13: shared not-connected card (overview + empty states of other pages).
 * Plain-language reason, auto-retry countdown, retry / switch-backend actions,
 * raw error only inside the expandable detail. Renders nothing while connected.
 */
@ComponentV2
export struct ConnStateCard {
  @Param pal: Palette = new Palette();
  @Local showDetail: boolean = false;

  build() {
    if (Store.get().connState === 'connecting') {
      Row({ space: 10 }) {
        LoadingProgress().width(18).height(18).color(this.pal.warn)
        Text(t('conn_connecting')).fontSize(15).fontColor(this.pal.text)
      }
      .width('100%')
      .padding(16)
      .borderRadius(18)
      .backgroundColor(rgba(this.pal.warn, 0.10))
      .border({ width: 1, color: rgba(this.pal.warn, 0.45) })
      .transition(Motion.rise())
    } else if (Store.get().connState === 'failed') {
      Column() {
        Row({ space: 8 }) {
          SymbolGlyph($r('sys.symbol.exclamationmark')).fontSize(18).fontColor([this.pal.bad])
          Text(t('conn_failed_title')).fontSize(16).fontWeight(FontWeight.Medium).fontColor(this.pal.text)
        }
        .width('100%')
        Text(t(connReasonKey(Store.get().connErrorKind)))
          .fontSize(14).lineHeight(20).fontColor(this.pal.subtle)
          .width('100%').margin({ top: 6 })
        if (Store.get().connRetryInSec > 0) {
          Text(t('conn_auto_retry_in', Store.get().connRetryInSec))
            .fontSize(13).fontColor(this.pal.warn)
            .width('100%').margin({ top: 6 })
        }
        Row({ space: 10 }) {
          Button(t('conn_retry_now'), { type: ButtonType.Capsule })
            .fontSize(14).height(36)
            .fontColor(this.pal.onPrimary)
            .backgroundColor(this.pal.primary)
            .onClick(() => {
              Store.get().retry();
            })
          Button(t('conn_switch_backend'), { type: ButtonType.Capsule })
            .fontSize(14).height(36)
            .fontColor(this.pal.text)
            .backgroundColor(this.pal.chip)
            .onClick(() => {
              Store.get().openBackendSettings();
            })
          if (Store.get().connErrorDetail.length > 0) {
            Text(this.showDetail ? t('conn_detail_hide') : t('conn_detail_show'))
              .fontSize(13).fontColor(this.pal.accent)
              .padding({ left: 6, right: 6, top: 8, bottom: 8 })
              .onClick(() => {
                this.showDetail = !this.showDetail;
              })
          }
        }
        .width('100%')
        .margin({ top: 12 })
        if (this.showDetail && Store.get().connErrorDetail.length > 0) {
          Text(Store.get().connErrorDetail)
            .fontSize(12).lineHeight(17).fontColor(this.pal.subtle)
            .copyOption(CopyOptions.LocalDevice)
            .width('100%').margin({ top: 10 })
            .padding(10)
            .borderRadius(10)
            .backgroundColor(this.pal.chip)
        }
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .padding(16)
      .borderRadius(18)
      .backgroundColor(rgba(this.pal.bad, 0.08))
      .border({ width: 1, color: rgba(this.pal.bad, 0.40) })
      .transition(Motion.rise())
    } else if (Store.get().connState !== 'connected') {
      Column() {
        Text(t('not_connected_yet')).fontSize(16).fontWeight(FontWeight.Medium).fontColor(this.pal.text)
        Text(t('conn_no_backend_hint'))
          .fontSize(14).lineHeight(20).fontColor(this.pal.subtle)
          .width('100%').margin({ top: 6 })
        Button(t('add_backend'), { type: ButtonType.Capsule })
          .fontSize(14).height(36)
          .fontColor(this.pal.onPrimary)
          .backgroundColor(this.pal.primary)
          .margin({ top: 12 })
          .onClick(() => {
            Store.get().openAddBackend();
          })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .padding(16)
      .borderRadius(18)
      .backgroundColor(rgba(this.pal.warn, 0.10))
      .border({ width: 1, color: rgba(this.pal.warn, 0.45) })
      .transition(Motion.rise())
    }
  }
}

@ComponentV2
export struct ProxyIcon {
  @Param url: string = '';
  @Param iconSize: number = 18;

  build() {
    if (this.url.length > 0) {
      Image(this.url)
        .width(this.iconSize)
        .height(this.iconSize)
        .objectFit(ImageFit.Contain)
        .margin({ right: 4 })
    }
  }
}

/** Page title row: title | status dot + backend address */
@ComponentV2
export struct HeaderStatus {
  @Param pal: Palette = new Palette();
  @Param title: string = '';
  @Param connState: string = 'idle';
  @Param address: string = '';
  @Param tag: string = '';

  dotColor(): string {
    if (this.connState === 'connected') {
      return this.pal.good;
    }
    if (this.connState === 'connecting') {
      return this.pal.warn;
    }
    if (this.connState === 'failed') {
      return this.pal.bad;
    }
    return this.pal.subtle;
  }

  build() {
    Row() {
      // 1.2.10: with no title (overview with a server label), the status dot + label alone fill the row
      if (this.title.length > 0) {
        Text(this.title).fontSize(17).fontWeight(FontWeight.Medium).fontColor(this.pal.text) // 1.5.14: slimmer title card
        Divider().vertical(true).height(16).color(this.pal.outline).margin({ left: 10, right: 10 })
      }
      Row().width(8).height(8).borderRadius(4).backgroundColor(this.dotColor())
      Text(this.address)
        .fontSize(this.title.length > 0 ? 13 : 17)
        .fontWeight(this.title.length > 0 ? FontWeight.Normal : FontWeight.Medium)
        .fontColor(this.title.length > 0 ? this.pal.subtle : this.pal.text)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
        .margin({ left: 8 })
      if (this.tag.length > 0) {
        Tag({ pal: this.pal, text: this.tag })
      }
    }
    .width('100%')
    .height(28) // 1.5.14: slimmer title row
    .alignItems(VerticalAlign.Center)
  }
}

/** Line chart (Kotlin LineChart): smooth Canvas curves + gradient fill */
@ComponentV2
export struct LineChart {
  @Param series: number[][] = [];
  @Param colors: string[] = [];
  @Param grid: string = '#E8EAED';
  @Param chartHeight: number = 160;
  /** mirror mode (overview speed): zero line centered, first series above it, second below (plotted negated) */
  @Param mirror: boolean = false;
  /** bars mode: draw each sample as a vertical bar instead of a smooth line */
  @Param bars: boolean = false;
  /** faint mode (stat-card backgrounds): softer stroke and fill so the curve stays behind the text */
  @Param faint: boolean = false;
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private c2d: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private ready: boolean = false;

  @Monitor('series', 'colors', 'grid', 'mirror', 'bars', 'faint')
  onData(): void {
    this.draw();
  }

  draw(): void {
    if (!this.ready) {
      return;
    }
    const ctx = this.c2d;
    const w = ctx.width;
    const h = ctx.height;
    if (w <= 0 || h <= 0) {
      return;
    }
    ctx.clearRect(0, 0, w, h);
    if (this.mirror) {
      this.drawMirror(w, h);
      return;
    }
    let max = 1;
    for (const s of this.series) {
      for (const v of s) {
        if (v > max) {
          max = v;
        }
      }
    }
    max = max * 1.15;
    ctx.strokeStyle = this.grid;
    ctx.lineWidth = 1;
    for (let i = 1; i <= 3; i++) {
      const y = h * i / 4;
      ctx.beginPath();
      ctx.moveTo(0, y);
      ctx.lineTo(w, y);
      ctx.stroke();
    }
    for (let si = 0; si < this.series.length; si++) {
      const data = this.series[si];
      const color = si < this.colors.length ? this.colors[si] : '#16A6E8';
      if (data.length < 2) {
        continue;
      }
      if (this.bars) {
        const slot = w / data.length;
        const bw = Math.max(1, slot * 0.62);
        ctx.fillStyle = rgba(color, 0.85);
        for (let i = 0; i < data.length; i++) {
          const y = h - (data[i] / max) * h;
          if (h - y <= 0) {
            continue;
          }
          ctx.fillRect(i * slot + (slot - bw) / 2, y, bw, h - y);
        }
        continue;
      }
      const step = w / (data.length - 1);
      const path = new Path2D();
      for (let i = 0; i < data.length; i++) {
        const x = i * step;
        const y = h - (data[i] / max) * h;
        if (i === 0) {
          path.moveTo(x, y);
        } else {
          const px = (i - 1) * step;
          const py = h - (data[i - 1] / max) * h;
          const cx = (px + x) / 2;
          path.bezierCurveTo(cx, py, cx, y, x, y);
        }
      }
      const fill = new Path2D();
      fill.addPath(path);
      fill.lineTo(w, h);
      fill.lineTo(0, h);
      fill.closePath();
      const grad = ctx.createLinearGradient(0, 0, 0, h);
      grad.addColorStop(0, rgba(color, this.faint ? 0.12 : 0.25));
      grad.addColorStop(1, rgba(color, 0));
      ctx.fillStyle = grad;
      ctx.fill(fill);
      ctx.strokeStyle = this.faint ? rgba(color, 0.5) : color;
      ctx.lineWidth = 2.5;
      ctx.lineCap = 'round';
      ctx.stroke(path);
    }
  }

  /** Mirror layout for the speed chart: the zero line sits at the vertical middle, the first
   *  series (download) rises above it and the second (upload) hangs below it as its negative,
   *  both on one shared scale so the two magnitudes stay comparable. */
  private drawMirror(w: number, h: number): void {
    const ctx = this.c2d;
    let max = 1;
    for (const s of this.series) {
      for (const v of s) {
        if (v > max) {
          max = v;
        }
      }
    }
    max = max * 1.15;
    const midY = h / 2;
    const half = h / 2;
    ctx.strokeStyle = this.grid;
    ctx.lineWidth = 1;
    for (let i = 1; i <= 3; i++) {
      const y = h * i / 4;
      ctx.beginPath();
      ctx.moveTo(0, y);
      ctx.lineTo(w, y);
      ctx.stroke();
    }
    for (let si = 0; si < this.series.length && si < 2; si++) {
      const data = this.series[si];
      const color = si < this.colors.length ? this.colors[si] : '#16A6E8';
      if (data.length < 2) {
        continue;
      }
      const below = si === 1;
      if (this.bars) {
        const slot = w / data.length;
        const bw = Math.max(1, slot * 0.62);
        ctx.fillStyle = rgba(color, 0.85);
        for (let i = 0; i < data.length; i++) {
          const y = midY + (below ? 1 : -1) * (data[i] / max) * half;
          const bh = Math.abs(midY - y);
          if (bh <= 0) {
            continue;
          }
          ctx.fillRect(i * slot + (slot - bw) / 2, below ? midY : y, bw, bh);
        }
        continue;
      }
      const step = w / (data.length - 1);
      const path = new Path2D();
      for (let i = 0; i < data.length; i++) {
        const x = i * step;
        const y = midY + (below ? 1 : -1) * (data[i] / max) * half;
        if (i === 0) {
          path.moveTo(x, y);
        } else {
          const px = (i - 1) * step;
          const py = midY + (below ? 1 : -1) * (data[i - 1] / max) * half;
          const cx = (px + x) / 2;
          path.bezierCurveTo(cx, py, cx, y, x, y);
        }
      }
      const fill = new Path2D();
      fill.addPath(path);
      fill.lineTo(w, midY);
      fill.lineTo(0, midY);
      fill.closePath();
      const grad = below ? ctx.createLinearGradient(0, midY, 0, h) : ctx.createLinearGradient(0, 0, 0, midY);
      if (below) {
        grad.addColorStop(0, rgba(color, 0));
        grad.addColorStop(1, rgba(color, 0.25));
      } else {
        grad.addColorStop(0, rgba(color, 0.25));
        grad.addColorStop(1, rgba(color, 0));
      }
      ctx.fillStyle = grad;
      ctx.fill(fill);
      ctx.strokeStyle = color;
      ctx.lineWidth = 2.5;
      ctx.lineCap = 'round';
      ctx.stroke(path);
    }
  }

  build() {
    Canvas(this.c2d)
      .width('100%')
      .height(this.chartHeight)
      .onReady(() => {
        this.ready = true;
        this.draw();
      })
      .onAreaChange(() => {
        this.draw();
      })
  }
}

@ComponentV2
export struct Legend {
  @Param pal: Palette = new Palette();
  @Param color: string = '#000000';
  @Param label: string = '';

  build() {
    Row() {
      Row().width(8).height(8).borderRadius(4.0).backgroundColor(this.color)
      Text(this.label).fontSize(12).fontColor(this.pal.subtle).margin({ left: 4 })
    }
    .margin({ right: 14 })
  }
}
