import { Store } from '../common/Store';

/**
 * Page title card (frosted): floats below the status bar and overlays the scrolling content.
 * 1.5.14: the card itself clears the status bar — the wrapper pads by the dynamic avoid-area
 * height (store.safeTop, updated on avoidAreaChange) plus an 8vp gap, so the card never
 * touches or slides under the status bar in any orientation / split-screen size; the card is
 * slimmer than before (tighter vertical padding) with the same 18vp radius and themed outline
 * as the content cards below it, side margins aligned with them (14vp).
 * Content scrolls underneath and is blurred; pages pad their content by the total height
 * (status-bar gap + card), which is reported through onHeight.
 *
 * Usage:
 *   Stack({ alignContent: Alignment.Top }) {
 *     List(...).padding({ top: this.headerH + 14 }).clipContent(ContentClipMode.BOUNDARY)
 *     GlassHeader({ onHeight: (h: number) => { this.headerH = h; } }) { ...header content... }
 *   }
 */
@ComponentV2
export struct GlassHeader {
  private store: Store = Store.get();
  /** Horizontal padding of the header content */
  @Param hPad: number = 12;
  @Event onHeight: (h: number) => void = (h: number) => {
  };

  @Builder
  emptyContent() {
  }

  @BuilderParam content: () => void = this.emptyContent;

  build() {
    Column() {
      Column() {
        this.content()
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .padding({ left: this.hPad, right: this.hPad, top: 7, bottom: 7 })
      .attributeModifier(this.store.glass('top'))
      .borderRadius(18)
      .border({
        width: 1,
        color: this.store.palette().outlineVariant
      })
      .clip(true)
      .shadow({
        radius: 12,
        color: this.store.palette().dark ? '#33000000' : '#14000000',
        offsetY: 2
      })
    }
    .width('100%')
    // 1.5.14: status-bar avoid area (dynamic) + gap; side margins align with content cards
    .padding({ left: 14, right: 14, top: this.store.safeTop + 8 })
    .onAreaChange((o: Area, n: Area) => {
      const h = Math.round(Number(n.height));
      if (h > 0) {
        this.onHeight(h);
      }
    })
  }
}

/** Initial header height guess (the real value comes from onAreaChange) */
export function headerGuess(rows: number): number {
  // safeTop + 8 gap + 7+7 card padding + slim rows
  return Store.get().safeTop + 22 + rows * 32 + (rows - 1) * 6;
}
