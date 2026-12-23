/**
 * MimiSSH invite card (1.5.10): recommends the same developer's SSH terminal.
 *
 * Used twice: at the top of the Overview with dismissible=true (the close button hides it
 * for good, persisted by MimiSshPromo; callers also skip rendering it once dismissed so no
 * empty gap is left in the column), and permanently in Settings > About with
 * dismissible=false. The wording only invites trying the app and leaving an honest review;
 * no rewards and no star-rating inducement. The icon is MimiSSH's own app icon, copied
 * from the developer's mimi-ssh project into this app's media resources (no remote image).
 */
import { Store } from '../common/Store';
import { MimiSshPromo, PROMO_OPEN_FAILED, PROMO_OPEN_WEB } from '../common/MimiSshPromo';
import { Motion } from '../common/Motion';
import { t } from '../common/I18n';

@ComponentV2
export struct MimiSshCard {
  private store: Store = Store.get();
  private promo: MimiSshPromo = MimiSshPromo.get();
  /** Overview instance: show the close button and honour the persisted dismissal */
  @Param dismissible: boolean = false;

  async download(): Promise<void> {
    const r = await MimiSshPromo.open(this.store.ctx);
    if (r === PROMO_OPEN_WEB) {
      this.store.toast(t('mimissh_open_web'));
    } else if (r === PROMO_OPEN_FAILED) {
      this.store.toast(t('mimissh_open_failed'));
    }
  }

  build() {
    if (!this.dismissible || !this.promo.dismissed) {
      Column({ space: 10 }) {
        Row({ space: 12 }) {
          Image($r('app.media.mimissh_icon'))
            .width(52)
            .height(52)
            .borderRadius(12)
            .objectFit(ImageFit.Cover)
          Column() {
            Text(t('mimissh_title'))
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.store.palette().text)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            Text(t('mimissh_sub'))
              .fontSize(12)
              .fontColor(this.store.palette().subtle)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .margin({ top: 3 })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)
          if (this.dismissible) {
            SymbolGlyph($r('sys.symbol.xmark_circle'))
              .fontSize(20)
              .fontColor([this.store.palette().subtle])
              .accessibilityText(t('close_btn'))
              .onClick(() => {
                this.promo.dismiss();
              })
          }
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
          .height(42)
          .fontColor(this.store.palette().onPrimary)
          .backgroundColor(this.store.palette().primary)
          .onClick(() => {
            this.download();
          })
      }
      .width('100%')
      .padding(16)
      .borderRadius(18)
      .attributeModifier(Store.get().glass('card'))
      .transition(Motion.reveal())
    }
  }
}
