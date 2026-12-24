/**
 * MimiSSH recommendation card (1.5.10; folded in 1.5.16 per AppGallery review).
 *
 * Lives only in Settings > About, collapsed by default and clearly labelled
 * "推荐应用 / Recommended app"; tapping the header expands the full text and the
 * download button. It is no longer shown on the Overview home page. The wording
 * only invites trying the app and leaving an honest review; no rewards and no
 * star-rating inducement. The icon is MimiSSH's own app icon, copied from the
 * developer's mimi-ssh project into this app's media resources (no remote image).
 */
import { Store } from '../common/Store';
import { MimiSshPromo, PROMO_OPEN_FAILED, PROMO_OPEN_WEB } from '../common/MimiSshPromo';
import { Motion } from '../common/Motion';
import { t } from '../common/I18n';

@ComponentV2
export struct MimiSshCard {
  private store: Store = Store.get();
  /** Collapsed by default (1.5.16 review fix); tap the header to expand */
  @Local expanded: boolean = false;

  async download(): Promise<void> {
    const r = await MimiSshPromo.open(this.store.ctx);
    if (r === PROMO_OPEN_WEB) {
      this.store.toast(t('mimissh_open_web'));
    } else if (r === PROMO_OPEN_FAILED) {
      this.store.toast(t('mimissh_open_failed'));
    }
  }

  build() {
    Column({ space: 10 }) {
      // Header: always visible, labelled as a recommendation, tap to fold/unfold
      Row({ space: 12 }) {
        Image($r('app.media.mimissh_icon'))
          .width(44)
          .height(44)
          .borderRadius(11)
          .objectFit(ImageFit.Cover)
        Column() {
          Text(t('mimissh_recommended'))
            .fontSize(11)
            .fontColor(this.store.palette().subtle)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(t('mimissh_title'))
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.store.palette().text)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .margin({ top: 2 })
          Text(t('mimissh_sub'))
            .fontSize(12)
            .fontColor(this.store.palette().subtle)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .margin({ top: 3 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        if (this.expanded) {
          SymbolGlyph($r('sys.symbol.chevron_up'))
            .fontSize(16)
            .fontColor([this.store.palette().subtle])
        } else {
          SymbolGlyph($r('sys.symbol.chevron_down'))
            .fontSize(16)
            .fontColor([this.store.palette().subtle])
        }
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      .onClick(() => {
        this.expanded = !this.expanded;
      })

      if (this.expanded) {
        Text(t('mimissh_body'))
          .fontSize(13)
          .lineHeight(19)
          .fontColor(this.store.palette().subtle)
          .width('100%')

        Button(t('mimissh_download'), { type: ButtonType.Capsule })
          .width('100%')
          .height(42)
          .fontColor(this.store.palette().onPrimary)
          .backgroundColor(this.store.palette().primary)
          .onClick(() => {
            this.download();
          })
      }
    }
    .width('100%')
    .padding(16)
    .borderRadius(18)
    .attributeModifier(Store.get().glass('card'))
    .transition(Motion.reveal())
  }
}
