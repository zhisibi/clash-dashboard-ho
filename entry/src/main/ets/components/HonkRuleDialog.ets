import { Store } from '../common/Store';
import { RoutingInsert } from '../common/DaeMode';
import { MANUAL_RULE_KINDS, RuleBasis, manualRuleCondition } from '../common/HonkRule';
import { DropdownChip } from './Widgets';
import { t } from '../common/I18n';

const POSITIONS: string[] = ['beforeMatched', 'bottom', 'top'];

/** 1.5.28: this dialog floats over the page without a backdrop blur, so
 * the glass palette's translucent sheet/chip let page text bleed through.
 * Force full opacity for every surface inside the dialog. */
function opaque(hex: string): string {
  return hex.length === 9 ? '#FF' + hex.substring(3) : hex;
}

/**
 * 1.5.25: web-panel "new rule" dialog, shared by the connections page and
 * the rules page (honk backends only). Basis / outbound (searchable,
 * grouped built-in vs groups) / insert position / live preview, with
 * Cancel / Apply (write now + reload) / Stage (write together later).
 * 1.5.26: also opened from the rules-page top-right menu (manual mode) —
 * the basis value is typed by hand and, with no matched rule, insert
 * positions are bottom (default) / top only.
 */
@ComponentV2
export struct HonkRuleDialog {
  private store: Store = Store.get();
  @Local basisIdx: number = 0;
  @Local manualValue: string = '';
  @Local outbound: string = '';
  @Local outbounds: string[] = ['direct', 'block'];
  @Local posIdx: number = 0;
  @Local pickerOpen: boolean = false;
  @Local filter: string = '';
  @Local busy: boolean = false;
  @Local firstRule: string = '';
  @Local fallbackLine: string = '';

  aboutToAppear(): void {
    const api = this.store.honkApi();
    if (api !== null) {
      api.nOutboundNames().then((names: string[]) => {
        this.outbounds = names;
      }).catch(() => {
      });
      api.nRoutingSummary().then((sum) => {
        this.firstRule = sum.firstRule;
        this.fallbackLine = sum.fallback;
      }).catch(() => {
      });
    }
  }

  manual(): boolean {
    return this.store.ruleDialogManual;
  }

  bases(): RuleBasis[] {
    return this.store.ruleDialogBases;
  }

  basisLabels(): string[] {
    if (this.manual()) {
      return MANUAL_RULE_KINDS.map((k: string) => t('rule_basis_' + k));
    }
    return this.bases().map((b: RuleBasis) => t('rule_basis_' + b.kind));
  }

  manualKind(): string {
    return MANUAL_RULE_KINDS[Math.min(this.basisIdx, MANUAL_RULE_KINDS.length - 1)];
  }

  condition(): string {
    if (this.manual()) {
      return manualRuleCondition(this.manualKind(), this.manualValue);
    }
    const bs = this.bases();
    if (bs.length === 0) {
      return '';
    }
    return bs[Math.min(this.basisIdx, bs.length - 1)].condition;
  }

  /** Manual mode has no matched rule: bottom (default) / top only */
  positions(): string[] {
    return this.manual() ? ['bottom', 'top'] : POSITIONS;
  }

  insertPosition(): string {
    const ps = this.positions();
    return ps[Math.min(this.posIdx, ps.length - 1)];
  }

  posLabels(): string[] {
    return this.positions().map((p: string) =>
      p === 'beforeMatched' ? t('rule_pos_before') : (p === 'bottom' ? t('rule_pos_bottom') : t('rule_pos_top')));
  }

  posHint(): string {
    if (this.insertPosition() === 'beforeMatched') {
      const m = this.store.ruleDialogMatched;
      return t('rule_pos_before_hint') + (m !== '' ? ' ' + m : '');
    }
    if (this.insertPosition() === 'bottom') {
      return t('rule_pos_bottom_hint') + (this.fallbackLine !== '' ? ' ' + this.fallbackLine : '');
    }
    return t('rule_pos_top_hint') + (this.firstRule !== '' ? ' ' + this.firstRule : '');
  }

  filteredOutbounds(): string[] {
    const f = this.filter.trim().toLowerCase();
    if (f === '') {
      return this.outbounds;
    }
    return this.outbounds.filter((n: string) => n.toLowerCase().indexOf(f) >= 0);
  }

  makeInsert(): RoutingInsert {
    const ins = new RoutingInsert();
    ins.condition = this.condition();
    ins.target = this.outbound;
    ins.position = this.insertPosition();
    ins.matched = this.store.ruleDialogMatched;
    return ins;
  }

  close(): void {
    this.store.ruleDialogOpen = false;
  }

  @Builder
  outboundPicker() {
    Column({ space: 6 }) {
      TextInput({ placeholder: t('rule_search_outbound'), text: this.filter })
        .height(40)
        .fontSize(14)
        .backgroundColor(opaque(this.store.palette().chip))
        .borderRadius(12)
        .onChange((v: string) => {
          this.filter = v;
        })
      Scroll() {
        Column({ space: 2 }) {
          ForEach(this.filteredOutbounds(), (name: string) => {
            Column() {
              if (name === 'direct') {
                Text(t('rule_group_builtin')).fontSize(12).fontColor(this.store.palette().subtle)
                  .width('100%').padding({ top: 6, bottom: 2 })
              }
              if (name !== 'direct' && name !== 'block' &&
                this.filteredOutbounds().indexOf(name) === this.filteredOutbounds().findIndex(
                  (n: string) => n !== 'direct' && n !== 'block')) {
                Text(t('rule_group_groups')).fontSize(12).fontColor(this.store.palette().subtle)
                  .width('100%').padding({ top: 6, bottom: 2 })
              }
              Row() {
                Text(name).fontSize(15).fontColor(this.store.palette().text).layoutWeight(1)
                  .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                if (this.outbound === name) {
                  SymbolGlyph($r('sys.symbol.checkmark')).fontSize(16)
                    .fontColor([this.store.palette().primary])
                }
              }
              .width('100%')
              .padding({ left: 10, right: 10, top: 9, bottom: 9 })
              .borderRadius(10)
              .backgroundColor(this.outbound === name ? opaque(this.store.palette().chip) : '#00000000')
              .onClick(() => {
                this.outbound = name;
                this.pickerOpen = false;
              })
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
          }, (name: string) => name)
        }
        .width('100%')
      }
      .width('100%')
      .constraintSize({ maxHeight: 260 })
      .align(Alignment.Top)
      .scrollBar(BarState.Auto)
      .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: true })
    }
    .width('100%')
    .padding(10)
    .borderRadius(14)
    .backgroundColor(opaque(this.store.palette().chip))
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('rgba(0,0,0,0.35)')
        .onClick(() => {
          this.close();
        })
      Scroll() {
        Column({ space: 10 }) {
          Text(t('rule_new')).fontSize(20).fontWeight(FontWeight.Medium)
            .fontColor(this.store.palette().text).width('100%')
          Text(t('rule_new_hint')).fontSize(13).lineHeight(19)
            .fontColor(this.store.palette().subtle).width('100%')

          Text(t('rule_basis')).fontSize(13).fontColor(this.store.palette().subtle).width('100%')
          DropdownChip({
            pal: this.store.palette(),
            label: this.basisLabels().length > 0 ? this.basisLabels()[this.basisIdx] : '-',
            options: this.basisLabels(),
            chipWidth: '100%',
            onSelect: (i: number) => {
              this.basisIdx = i;
            }
          })
          if (this.manual()) {
            TextInput({
              placeholder: (this.manualKind() === 'dip' || this.manualKind() === 'sip') ?
                t('rule_value_ph_ip') : t('rule_value_ph_domain'),
              text: this.manualValue
            })
              .height(44)
              .fontSize(15)
              .backgroundColor(opaque(this.store.palette().chip))
              .borderRadius(14)
              .onChange((v: string) => {
                this.manualValue = v;
              })
            if (this.manualValue.trim() !== '' && this.condition() === '') {
              Text(t('rule_value_invalid')).fontSize(12).fontColor('#E5484D').width('100%')
            }
          }

          Row({ space: 10 }) {
            Column({ space: 6 }) {
              Text(t('rule_outbound')).fontSize(13).fontColor(this.store.palette().subtle).width('100%')
              Row() {
                Text(this.outbound === '' ? t('rule_pick_outbound') : this.outbound)
                  .fontSize(15).fontColor(this.store.palette().text).layoutWeight(1)
                  .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                SymbolGlyph($r('sys.symbol.chevron_down')).fontSize(14)
                  .fontColor([this.store.palette().subtle])
              }
              .width('100%')
              .height(44)
              .padding({ left: 14, right: 12 })
              .borderRadius(14)
              .backgroundColor(opaque(this.store.palette().chip))
              .onClick(() => {
                this.pickerOpen = !this.pickerOpen;
              })
              if (this.store.ruleDialogCurrent !== '') {
                Text(t('rule_current', this.store.ruleDialogCurrent)).fontSize(12)
                  .fontColor(this.store.palette().subtle).width('100%')
              }
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)

            Column({ space: 6 }) {
              Text(t('rule_insert_pos')).fontSize(13).fontColor(this.store.palette().subtle).width('100%')
              DropdownChip({
                pal: this.store.palette(),
                label: this.posLabels()[this.posIdx],
                options: this.posLabels(),
                chipWidth: '100%',
                onSelect: (i: number) => {
                  this.posIdx = i;
                }
              })
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
          }
          .width('100%')
          .alignItems(VerticalAlign.Top)

          if (this.pickerOpen) {
            this.outboundPicker()
          }

          Text(this.posHint()).fontSize(13).fontColor(this.store.palette().subtle).width('100%')
          Text((this.condition() === '' ? '-' : this.condition()) +
            (this.outbound === '' ? '' : ' -> ' + this.outbound))
            .fontSize(14)
            .fontFamily('monospace')
            .fontColor(this.store.palette().primary)
            .width('100%')

          Row({ space: 8 }) {
            Blank()
            Button(t('cancel'), { type: ButtonType.Capsule })
              .height(42)
              .fontColor(this.store.palette().text)
              .backgroundColor(opaque(this.store.palette().chip))
              .onClick(() => {
                this.close();
              })
            Button(t('rule_apply'), { type: ButtonType.Capsule })
              .height(42)
              .enabled(this.outbound !== '' && this.condition() !== '' && !this.busy)
              .fontColor(this.store.palette().onPrimary)
              .backgroundColor(this.store.palette().primary)
              .onClick(() => {
                this.busy = true;
                this.store.applyRuleNow(this.makeInsert()).then((ok: boolean) => {
                  this.busy = false;
                  if (ok) {
                    this.close();
                  }
                });
              })
            Button(t('rule_stage'), { type: ButtonType.Capsule })
              .height(42)
              .enabled(this.outbound !== '' && this.condition() !== '' && !this.busy)
              .fontColor(this.store.palette().text)
              .backgroundColor(opaque(this.store.palette().chip))
              .onClick(() => {
                this.store.stageRule(this.makeInsert());
                this.close();
              })
          }
          .width('100%')
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .padding(20)
      }
      .width(this.store.winW >= 840 ? 560 : '92%')
      .constraintSize({ maxHeight: '92%' })
      .align(Alignment.Top)
      .scrollBar(BarState.Off)
      .backgroundColor(opaque(this.store.palette().sheet))
      .borderRadius(24)
      .shadow({ radius: 24, color: 'rgba(0,0,0,0.25)', offsetY: 8 })
      .onClick(() => {
        // consume taps so they do not reach the mask
      })
    }
    .width('100%')
    .height('100%')
  }
}
