import { SyncOptions, defaultSyncOptions } from '../common/BatchRules';
import { EDITOR_CORNER_RADIUS } from '../common/EditorTheme';
import { formatToneValue } from '../common/ToneAdjustments';

@Component
export struct BatchSyncSheet {
  sourceIndex: number = 0;
  sourceHasMaterials: boolean = false;
  sourceFilmLabel: string = '';
  sourcePaperLabel: string = '';
  sourceReversal: boolean = false;
  sourceValues: number[] = [0, 1, 1, 1];
  sourceTone: number[] = [0, 0, 0];
  sourceBorderLabel: string = '无边框';
  sourceCropRatio: string = 'free';
  targetCount: number = 0;
  targetDescription: string = '';
  onCancel: () => void = () => {};
  onApply: (options: SyncOptions) => void = () => {};

  @State private syncMaterials: boolean = true;
  @State private syncTone: boolean = true;
  @State private syncEffects: boolean = true;
  @State private syncExposure: boolean = false;
  @State private syncBorder: boolean = true;
  @State private syncCropRatio: boolean = false;

  aboutToAppear(): void {
    const defaults = defaultSyncOptions();
    this.syncMaterials = defaults.materials;
    this.syncTone = defaults.tone;
    this.syncEffects = this.sourceHasMaterials && defaults.effects;
    this.syncExposure = this.sourceHasMaterials && defaults.exposure;
    this.syncBorder = defaults.border;
    this.syncCropRatio = defaults.cropRatio;
  }

  private materialsSummary(): string {
    if (!this.sourceHasMaterials) return '未选胶片与相纸（将清除目标照片的材料）';
    if (this.sourceReversal) return this.sourceFilmLabel + ' · 反转片直扫';
    return this.sourceFilmLabel + ' × ' + this.sourcePaperLabel;
  }

  private toneSummary(): string {
    return '色温 ' + formatToneValue(this.sourceTone[0] ?? 0) +
      ' · 对比度 ' + formatToneValue(this.sourceTone[1] ?? 0) +
      ' · 饱和度 ' + formatToneValue(this.sourceTone[2] ?? 0);
  }

  private effectsSummary(): string {
    if (!this.sourceHasMaterials) return '当前照片未选胶片，无法应用此项';
    return '颗粒 ' + this.sourceValues[1].toFixed(1) + '× · 光晕 ' + this.sourceValues[2].toFixed(1) +
      '× · 眩光 ' + this.sourceValues[3].toFixed(1) + '×';
  }

  private exposureSummary(): string {
    if (!this.sourceHasMaterials) return '当前照片未选胶片，无法应用曝光';
    const ev = this.sourceValues[0];
    return (ev >= 0 ? '+' : '') + ev.toFixed(1) + ' EV（各张光线不同，默认不勾选）';
  }

  private cropRatioSummary(): string {
    if (this.sourceCropRatio === 'free') return '自由（恢复完整画面，保留各张旋转）';
    if (this.sourceCropRatio === 'original') return '原始比例（保留各张旋转角度）';
    return this.sourceCropRatio + '（保留各张旋转与边框取景）';
  }

  private anySelected(): boolean {
    return this.syncMaterials || this.syncTone || this.syncEffects || this.syncExposure || this.syncBorder || this.syncCropRatio;
  }

  @Builder
  optionRow(title: string, detail: string, checked: boolean, enabled: boolean, onToggle: () => void) {
    Row({ space: 10 }) {
      Column({ space: 2 }) {
        Text(title).fontSize(14).fontWeight(FontWeight.Medium).fontColor(enabled ? '#F2ECE5' : '#85807A')
        Text(detail).fontSize(11.5).fontColor(enabled ? '#AEA79E' : '#6A6560').maxLines(2)
      }.alignItems(HorizontalAlign.Start).layoutWeight(1)

      Stack() {
        if (checked && enabled) {
          Text('✓').fontSize(12).fontWeight(FontWeight.Bold).fontColor('#2B2116')
        }
      }.width(22).height(22).borderRadius(6)
        .backgroundColor(checked && enabled ? '#EFBD70' : Color.Transparent)
        .border({ width: 1.5, color: checked && enabled ? '#EFBD70' : (enabled ? '#6E6A66' : '#44413E'), radius: 6 })
    }.width('100%').padding({ left: 12, right: 12, top: 10, bottom: 10 }).borderRadius(EDITOR_CORNER_RADIUS)
      .backgroundColor(checked && enabled ? '#312B24' : '#2D2C2E')
      .border({ width: 1, color: checked && enabled ? '#7A613B' : '#3C3A3B', radius: EDITOR_CORNER_RADIUS })
      .opacity(enabled ? 1 : 0.55)
      .enabled(enabled)
      .onClick(() => onToggle())
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Column() {}.width('100%').height('100%').backgroundColor('#73000000').onClick(() => this.onCancel())

      Column({ space: 10 }) {
        Row() {
          Text('应用第 ' + String(this.sourceIndex + 1).padStart(2, '0') + ' 张设置')
            .fontSize(17).fontWeight(FontWeight.Bold).fontColor('#F2ECE5').layoutWeight(1)
          Text(this.targetDescription).fontSize(12).fontWeight(FontWeight.Medium).fontColor('#EFBD70')
        }.width('100%')

        Text('仅将勾选项应用到目标照片，其余保持不变')
          .fontSize(12).fontColor('#B8B0A6').width('100%')

        Column({ space: 7 }) {
          this.optionRow('胶片与相纸', this.materialsSummary(), this.syncMaterials, true, () => {
            this.syncMaterials = !this.syncMaterials;
          })
          this.optionRow('色彩与影调', this.toneSummary(), this.syncTone, true, () => {
            this.syncTone = !this.syncTone;
          })
          this.optionRow('颗粒 · 光晕 · 眩光', this.effectsSummary(), this.syncEffects,
            this.sourceHasMaterials, () => {
              this.syncEffects = !this.syncEffects;
            })
          this.optionRow('曝光', this.exposureSummary(), this.syncExposure,
            this.sourceHasMaterials, () => {
              this.syncExposure = !this.syncExposure;
            })
          this.optionRow('边框', this.sourceBorderLabel + '（按各张画面比例适配）', this.syncBorder, true, () => {
            this.syncBorder = !this.syncBorder;
          })
          this.optionRow('裁切比例', this.cropRatioSummary(), this.syncCropRatio, true, () => {
            this.syncCropRatio = !this.syncCropRatio;
          })
        }.width('100%').margin({ top: 2 })

        Row({ space: 10 }) {
          Button('取消', { type: ButtonType.Normal })
            .layoutWeight(1).height(42).borderRadius(EDITOR_CORNER_RADIUS)
            .backgroundColor('#343233').fontColor('#ECE5DC').fontSize(15)
            .onClick(() => this.onCancel())
          Button('应用到 ' + this.targetCount + ' 张照片', { type: ButtonType.Normal })
            .id('batch-sync-apply-button')
            .layoutWeight(1.5).height(42).borderRadius(EDITOR_CORNER_RADIUS)
            .backgroundColor('#EFBD70').fontColor('#32271D').fontSize(15).fontWeight(FontWeight.Medium)
            .enabled(this.targetCount > 0 && this.anySelected())
            .onClick(() => {
              this.onApply({
                materials: this.syncMaterials,
                tone: this.syncTone,
                effects: this.sourceHasMaterials && this.syncEffects,
                exposure: this.sourceHasMaterials && this.syncExposure,
                border: this.syncBorder,
                cropRatio: this.syncCropRatio
              });
            })
        }.width('100%').margin({ top: 4 })
      }.width('90%').constraintSize({ maxWidth: 420 }).padding(18)
        .backgroundColor('#242426').borderRadius(16)
        .border({ width: 0.5, color: '#50473F', radius: 16 })
    }.width('100%').height('100%').id('batch-sync-sheet')
  }
}
