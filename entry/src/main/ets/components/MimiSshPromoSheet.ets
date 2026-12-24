/**
 * One-time delayed MimiSSH recommendation popup content (1.5.16).
 *
 * Shown as a sheet on the Overview page only when MimiSshPromo says it is due
 * (installed/upgraded at least 3 days and launched at least 3 times; never on
 * first launch). The title is explicitly labelled "推荐应用 / Recommended app".
 * Download, Rate and Close all mark it done forever; dismissing the sheet by
 * mask tap or Esc does the same (handled by the caller in Index).
 */
import { Store } from '../common/Store';
import { MimiSshPromo, PROMO_OPEN_FAILED, PROMO_OPEN_WEB } from '../common/MimiSshPromo';
import { t } from '../common/I18n';

@ComponentV2
export struct MimiSshPromoSheet {
  private store: Store = Store.get();
  private promo: MimiSshPromo = MimiSshPromo.get();
  @Event onClose: () => void = () => {};

  async openStore(): Promise<void> {
    this.promo.markDone();
    this.onClose();
    const r = await MimiSshPromo.open(this.store.ctx);
    if (r === PROMO_OPEN_WEB) {
      this.store.toast(t('mimissh_open_web'));
    } else if (r === PROMO_OPEN_FAILED) {
      this.store.toast(t('mimissh_open_failed'));
    }
  }

  build() {
    Column({ space: 12 }) {
      Row({ space: 12 }) {
        Image($r('app.media.mimissh_icon'))
          .width(52)
          .height(52)
          .borderRadius(12)
          .objectFit(ImageFit.Cover)
        Column() {
          Text(t('mimissh_recommended'))
            .fontSize(12)
            .fontColor(this.store.palette().subtle)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(t('mimissh_title'))
            .fontSize(17)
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
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Text(t('mimissh_body'))
        .fontSize(13)
        .lineHeight(19)
        .fontColor(this.store.palette().subtle)
        .width('100%')

      Button(t('mimissh_download'), { type: ButtonType.Capsule })
        .width('100%')
        .height(44)
        .fontColor(this.store.palette().onPrimary)
        .backgroundColor(this.store.palette().primary)
        .onClick(() => {
          this.openStore();
        })
      Row({ space: 12 }) {
        Button(t('mimissh_rate'), { type: ButtonType.Capsule })
          .layoutWeight(1)
          .height(42)
          .fontColor(this.store.palette().text)
          .backgroundColor(this.store.palette().chip)
          .onClick(() => {
            this.openStore();
          })
        Button(t('close_btn'), { type: ButtonType.Capsule })
          .layoutWeight(1)
          .height(42)
          .fontColor(this.store.palette().text)
          .backgroundColor(this.store.palette().chip)
          .onClick(() => {
            this.promo.markDone();
            this.onClose();
          })
      }
      .width('100%')
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 8, bottom: 20 })
    .alignItems(HorizontalAlign.Start)
  }
}
