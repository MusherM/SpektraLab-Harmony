import { image } from '@kit.ImageKit';
import { EDITOR_CORNER_RADIUS } from '../common/EditorTheme';
import { EXPORT_QUALITY_OPTIONS, ExportQuality, exportQualityLabel } from '../common/ExportQuality';

@Component
export struct BatchExportModal {
  @Prop modalState: string = 'confirm';
  @Prop exportFormat: string = 'JPEG';
  @Prop exportQuality: string = 'HIGH';
  @Prop targetCount: number = 0;
  @Prop exportableCount: number = 0;
  @Prop skippedRawCount: number = 0;
  @Prop skippedUneditedCount: number = 0;
  @Prop skippedFailedCount: number = 0;
  @Prop currentStep: number = 0;
  @Prop totalSteps: number = 0;
  @Prop savedCount: number = 0;
  @Prop failedCount: number = 0;
  @Prop cancelledRemaining: boolean = false;
  @Prop currentName: string = '';
  @Prop currentStockLabel: string = '';
  @Prop currentStage: string = '';
  @Prop thumbRevision: number = 0;
  @Prop failedNamesText: string = '';
  @Prop errorMessage: string = '';
  getCurrentThumb: () => image.PixelMap | undefined = () => undefined;
  onSelectQuality: (quality: ExportQuality) => void = () => {};
  onStartExport: () => void = () => {};
  onResumeGrant: () => void = () => {};
  onRetryFailed: () => void = () => {};
  onCancelExport: () => void = () => {};
  onClose: () => void = () => {};
  @State private apertureAngle: number = 0;

  private activeThumb(): image.PixelMap | undefined {
    if (this.thumbRevision < 0 || this.currentStep < 0) return undefined;
    return this.getCurrentThumb();
  }

  private skipMessage(): string {
    const parts: string[] = [];
    if (this.skippedRawCount > 0) parts.push(this.skippedRawCount + ' 张 RAW 未选胶片');
    if (this.skippedUneditedCount > 0) parts.push(this.skippedUneditedCount + ' 张未做调整');
    if (this.skippedFailedCount > 0) parts.push(this.skippedFailedCount + ' 张无法读取');
    if (parts.length === 0) return '';
    return '将自动跳过：' + parts.join('、') + '。';
  }

  private progressPercent(): number {
    if (this.totalSteps <= 0) return 0;
    return Math.min(100, Math.round(this.currentStep * 100 / this.totalSteps));
  }

  private remainingGrantCount(): number {
    return Math.max(1, this.totalSteps - this.savedCount - this.failedCount);
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Column() {}.width('100%').height('100%').backgroundColor('#73000000')
        .onClick(() => {
          if (this.modalState === 'confirm' || this.modalState === 'done') this.onClose();
        })

      Column({ space: 12 }) {
        if (this.modalState === 'confirm') {
          Row() {
            Text('导出本组照片').fontSize(18).fontWeight(FontWeight.Bold).fontColor('#F2ECE5').layoutWeight(1)
            Text(this.exportableCount + ' 张可保存').fontSize(13).fontWeight(FontWeight.Medium).fontColor('#EFBD70')
          }.width('100%')

          Row() {
            Text('导出范围').fontSize(13).fontColor('#C8BEB2')
            Blank().layoutWeight(1)
            Text(this.exportableCount + ' / ' + this.targetCount + ' 张').fontSize(13).fontWeight(FontWeight.Medium)
              .fontColor('#F2ECE5')
          }.width('100%').padding(12).backgroundColor('#2B2A2C').borderRadius(EDITOR_CORNER_RADIUS)

          Row({ space: 8 }) {
            Text('格式与画质').fontSize(13).fontColor('#C8BEB2')
            Blank().layoutWeight(1)
            Text(this.exportFormat + ' ·').fontSize(13).fontColor('#F2ECE5')
            ForEach(EXPORT_QUALITY_OPTIONS, (quality: ExportQuality) => {
              Button(exportQualityLabel(quality), { type: ButtonType.Normal })
                .height(28).padding({ left: 10, right: 10 }).borderRadius(7).fontSize(12)
                .backgroundColor(this.exportQuality === quality ? '#EFBD70' : '#383638')
                .fontColor(this.exportQuality === quality ? '#32271D' : '#ECEAE5')
                .onClick(() => this.onSelectQuality(quality))
            })
          }.width('100%').padding(12).backgroundColor('#2B2A2C').borderRadius(EDITOR_CORNER_RADIUS)

          if (this.skipMessage().length > 0) {
            Text(this.skipMessage()).fontSize(12).lineHeight(18).fontColor('#F4C3A2')
              .width('100%').padding(10).borderRadius(EDITOR_CORNER_RADIUS)
              .backgroundColor('#24E58C5A').border({ width: 0.5, color: '#66E58C5A', radius: EDITOR_CORNER_RADIUS })
          }

          if (this.errorMessage.length > 0) {
            Text(this.errorMessage).fontSize(12).fontColor('#F4C3A2').width('100%')
          }

          Row({ space: 10 }) {
            Button('返回调整', { type: ButtonType.Normal })
              .layoutWeight(1).height(44).borderRadius(EDITOR_CORNER_RADIUS)
              .backgroundColor('#343233').fontColor('#ECE5DC').fontSize(15)
              .onClick(() => this.onClose())
            Column() {
              SaveButton({ icon: SaveIconStyle.LINES, text: SaveDescription.SAVE, buttonType: ButtonType.Normal })
                .width('100%').height(44).borderRadius(EDITOR_CORNER_RADIUS).backgroundColor('#EFBD70')
                .iconSize(17).iconColor('#32271D').fontSize(15).fontColor('#32271D').textIconSpace(6)
                .enabled(this.exportableCount > 0)
                .onClick((_event: ClickEvent, result: SaveButtonOnClickResult) => {
                  if (result === SaveButtonOnClickResult.SUCCESS) this.onStartExport();
                })
            }.layoutWeight(1.5)
          }.width('100%').margin({ top: 4 })
        } else if (this.modalState === 'running') {
          Row({ space: 12 }) {
            if (this.activeThumb()) {
              Image(this.activeThumb()).width(48).height(48).borderRadius(8).objectFit(ImageFit.Cover)
            } else {
              Stack() {
                Image($r('app.media.developing_aperture')).width(24).height(24).rotate({ angle: this.apertureAngle })
                  .onAppear(() => {
                    this.getUIContext().animateTo({ duration: 3600, iterations: -1, curve: Curve.Linear }, () => {
                      this.apertureAngle = 360;
                    });
                  })
              }.width(48).height(48).borderRadius(8).backgroundColor('#2D2C2E')
            }
            Column({ space: 3 }) {
              Text('正在冲印第 ' + this.currentStep + ' / ' + this.totalSteps + ' 张')
                .fontSize(15).fontWeight(FontWeight.Bold).fontColor('#F2ECE5')
              Text(this.currentName + (this.currentStockLabel ? ' · ' + this.currentStockLabel : ''))
                .fontSize(12).fontColor('#BEB6AC').maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              if (this.currentStage) {
                Text(this.currentStage).fontSize(11).fontColor('#EFBD70')
              }
            }.alignItems(HorizontalAlign.Start).layoutWeight(1)
            Text(this.progressPercent() + '%').fontSize(13).fontWeight(FontWeight.Bold).fontColor('#EFBD70')
          }.width('100%')

          Progress({ value: this.currentStep, total: Math.max(1, this.totalSteps), type: ProgressType.Linear })
            .width('100%').height(8).color('#EFBD70').backgroundColor('#353334')

          Row() {
            Text('已保存 ' + this.savedCount + ' 张到相册').fontSize(12).fontColor('#A9A29A').layoutWeight(1)
            Button('停止导出', { type: ButtonType.Normal })
              .height(34).padding({ left: 14, right: 14 }).borderRadius(8)
              .backgroundColor('#343233').fontColor('#ECE5DC').fontSize(13)
              .onClick(() => this.onCancelExport())
          }.width('100%')
        } else if (this.modalState === 'waitingGrant') {
          Text('继续写入相册').fontSize(17).fontWeight(FontWeight.Bold).fontColor('#FFDA9E').width('100%')
          Text('已保存 ' + this.savedCount + ' 张，第 ' + this.currentStep + ' 张已冲印完成。再点一次保存即可继续写入剩余 ' +
            this.remainingGrantCount() + ' 张，无需重新冲印。')
            .fontSize(13).lineHeight(20).fontColor('#F2D6A7').width('100%').padding(12)
            .backgroundColor('#20EFBD70').borderRadius(EDITOR_CORNER_RADIUS)
            .border({ width: 0.5, color: '#59EFBD70', radius: EDITOR_CORNER_RADIUS })

          Row({ space: 10 }) {
            Button('停止导出', { type: ButtonType.Normal })
              .layoutWeight(1).height(44).borderRadius(EDITOR_CORNER_RADIUS)
              .backgroundColor('#343233').fontColor('#ECE5DC').fontSize(15)
              .onClick(() => this.onCancelExport())
            Column() {
              SaveButton({ icon: SaveIconStyle.LINES, text: SaveDescription.SAVE, buttonType: ButtonType.Normal })
                .width('100%').height(44).borderRadius(EDITOR_CORNER_RADIUS).backgroundColor('#EFBD70')
                .iconSize(17).iconColor('#32271D').fontSize(15).fontColor('#32271D').textIconSpace(6)
                .onClick((_event: ClickEvent, result: SaveButtonOnClickResult) => {
                  if (result === SaveButtonOnClickResult.SUCCESS) this.onResumeGrant();
                })
            }.layoutWeight(1.5)
          }.width('100%').margin({ top: 4 })
        } else {
          Text(this.cancelledRemaining ? '导出已停止' : (this.failedCount > 0 ? '部分照片导出完成' : '导出完成'))
            .fontSize(18).fontWeight(FontWeight.Bold).fontColor('#F2ECE5').width('100%')

          Text('已保存 ' + this.savedCount + ' 张到相册' +
            (this.failedCount > 0 ? '，' + this.failedCount + ' 张失败' : '') +
            (this.cancelledRemaining ? '，其余照片未导出' : '') + '。')
            .fontSize(13).lineHeight(20).fontColor('#D8D1C8').width('100%')

          if (this.failedNamesText.length > 0) {
            Text('失败文件：' + this.failedNamesText)
              .fontSize(12).lineHeight(18).fontColor('#F4C3A2').width('100%')
              .padding(10).borderRadius(EDITOR_CORNER_RADIUS).backgroundColor('#24E58C5A')
          }

          Row({ space: 10 }) {
            Button('完成', { type: ButtonType.Normal })
              .layoutWeight(1).height(44).borderRadius(EDITOR_CORNER_RADIUS)
              .backgroundColor(this.failedCount > 0 ? '#343233' : '#EFBD70')
              .fontColor(this.failedCount > 0 ? '#ECE5DC' : '#32271D')
              .fontSize(15).fontWeight(FontWeight.Medium)
              .onClick(() => this.onClose())
            if (this.failedCount > 0) {
              Column() {
                SaveButton({ icon: SaveIconStyle.LINES, text: SaveDescription.SAVE, buttonType: ButtonType.Normal })
                  .width('100%').height(44).borderRadius(EDITOR_CORNER_RADIUS).backgroundColor('#EFBD70')
                  .iconSize(17).iconColor('#32271D').fontSize(15).fontColor('#32271D').textIconSpace(6)
                  .onClick((_event: ClickEvent, result: SaveButtonOnClickResult) => {
                    if (result === SaveButtonOnClickResult.SUCCESS) this.onRetryFailed();
                  })
              }.layoutWeight(1.3)
            }
          }.width('100%').margin({ top: 4 })
        }
      }.width('90%').constraintSize({ maxWidth: 400 }).padding(18)
        .backgroundColor('#242426').borderRadius(16)
        .border({ width: 0.5, color: '#50473F', radius: 16 })
    }.width('100%').height('100%').id('batch-export-modal')
  }
}
