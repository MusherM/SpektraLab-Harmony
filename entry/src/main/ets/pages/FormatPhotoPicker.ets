import { BaseItemInfo, MaxCountType, PhotoPickerComponent, PickerColorMode, PickerController, PickerOptions, SelectMode } from '@ohos.file.PhotoPickerComponent';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { fileUri } from '@kit.CoreFileKit';
import { AppLog } from '../common/AppLog';
import { BATCH_MAX_PHOTOS, isKnownRawFilename } from '../common/BatchRules';
import { EDITOR_CORNER_RADIUS } from '../common/EditorTheme';

const RAW_MIME_TYPES: string[] = [
  'image/x-adobe-dng', 'image/x-canon-cr2', 'image/x-canon-cr3',
  'image/x-nikon-nef', 'image/x-nikon-nrw', 'image/x-sony-arw',
  'image/x-fuji-raf', 'image/x-panasonic-rw2', 'image/x-olympus-orf', 'image/x-pentax-pef'
];

@Component
export struct FormatPhotoPicker {
  maxCount: number = BATCH_MAX_PHOTOS;
  appendMode: boolean = false;
  recipeLabel: string = '';
  onCancel: () => void = () => {};
  onConfirm: (uris: string[]) => void = () => {};
  @State private controller: PickerController = new PickerController();
  private options: PickerOptions = new PickerOptions();
  @State private format: string = '全部';
  @State private uris: string[] = [];
  @State private ready: boolean = false;
  @State private updating: boolean = false;
  @State private message: string = '';
  @State private showFormatHelp: boolean = false;
  private requestedFormat: string = '全部';
  private active: boolean = false;

  private normalizedMax(): number {
    return Math.max(1, Math.min(BATCH_MAX_PHOTOS, Math.floor(this.maxCount)));
  }

  aboutToAppear(): void {
    this.active = true;
    const limit = this.normalizedMax();
    this.options.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
    this.options.selectMode = SelectMode.MULTI_SELECT;
    this.options.maxSelectNumber = limit;
    this.options.maxPhotoSelectNumber = limit;
    this.options.isSlidingSelectionSupported = limit > 1;
    this.options.isRepeatSelectSupported = false;
    this.options.checkBoxColor = '#FFEFBD70';
    this.options.checkboxTextColor = '#FFEFBD70';
    this.options.backgroundColor = '#FF171819';
    this.options.uiComponentColorMode = PickerColorMode.DARK;
    this.options.photoBrowserBackgroundColorMode = PickerColorMode.DARK;
    this.options.preferredCompatibleMode = photoAccessHelper.PreferredCompatibleMode.CURRENT;
    if (limit <= 1) {
      this.options.singleSelectionMode = photoAccessHelper.SingleSelectionMode.SELECT_MODE;
    }
    this.options.isPhotoTakingSupported = false;
  }

  aboutToDisappear(): void { this.active = false; }

  private selectedRawCount(): number {
    let count = 0;
    for (const uri of this.uris) {
      try {
        if (isKnownRawFilename(new fileUri.FileUri(uri).name)) count++;
      } catch (_) {}
    }
    return count;
  }

  private confirmText(): string {
    if (this.uris.length <= 1) return this.appendMode ? '添加' : '导入';
    return (this.appendMode ? '添加 (' : '导入 (') + this.uris.length + ')';
  }

  private async filter(format: string): Promise<void> {
    if (!this.ready || format === this.requestedFormat) return;
    this.requestedFormat = format;
    if (this.updating) return;
    this.updating = true;
    this.message = '';
    try {
      while (this.active && this.requestedFormat !== this.format) {
        const next = this.requestedFormat;
        const mimeArray = next === '全部' ? ['image/*'] : RAW_MIME_TYPES;
        let cleared = false;
        try {
          await this.controller.updatePickerOptions({
            mimeTypeFilter: { mimeTypeArray: mimeArray },
            preselectedUris: this.uris.slice()
          });
        } catch (_) {
          await this.controller.updatePickerOptions({
            mimeTypeFilter: { mimeTypeArray: mimeArray },
            preselectedUris: []
          });
          cleared = true;
        }
        if (!this.active) return;
        if (cleared) this.uris = [];
        this.format = next;
      }
    } catch (err) {
      if (!this.active) return;
      this.requestedFormat = this.format;
      AppLog.failure('photo filter', err as BusinessError);
      this.message = '切换格式失败，请重试';
    } finally { this.updating = false; }
  }

  private handleSelect(uri: string): void {
    this.message = '';
    const limit = this.normalizedMax();
    if (limit === 1) {
      this.uris = [uri];
      return;
    }
    if (this.uris.includes(uri)) return;
    if (this.uris.length >= limit) {
      this.message = '单次最多选择 ' + limit + ' 张照片';
      return;
    }
    this.uris = this.uris.concat([uri]);
  }

  private handleDeselect(uri: string): void {
    this.message = '';
    if (this.uris.includes(uri)) {
      this.uris = this.uris.filter((item: string) => item !== uri);
    }
  }

  private handleDeleted(infos: Array<BaseItemInfo>): void {
    const deleted = new Set<string>();
    for (const info of infos) {
      if (info.uri) deleted.add(info.uri);
    }
    if (deleted.size === 0) return;
    this.uris = this.uris.filter((uri: string) => !deleted.has(uri));
  }

  build() {
    Column() {
      Row() {
        Button('取消').backgroundColor(Color.Transparent).fontColor('#ECEAE5').onClick(this.onCancel)
        Text(this.appendMode ? '添加照片' : '选择原图').fontSize(18).fontWeight(FontWeight.Medium)
          .fontColor('#F2ECE5').layoutWeight(1).textAlign(TextAlign.Center)
        Button(this.confirmText(), { type: ButtonType.Normal })
          .height(34).padding({ left: 14, right: 14 }).borderRadius(EDITOR_CORNER_RADIUS)
          .backgroundColor('#EFBD70').fontColor('#171819').fontSize(14).fontWeight(FontWeight.Medium)
          .enabled(this.uris.length > 0 && !this.updating)
          .onClick(() => this.onConfirm(this.uris.slice()))
      }.width('100%').height(54).padding({ left: 10, right: 14 })

      Row({ space: 10 }) {
        ForEach(['全部', 'RAW'], (format: string) => {
          Button(format).backgroundColor(this.format === format ? '#EFBD70' : '#302F30')
            .fontColor(this.format === format ? '#171819' : '#ECEAE5')
            .enabled(this.ready).onClick(() => this.filter(format))
        })
        Blank().layoutWeight(1)
        if (this.normalizedMax() > 1) {
          Text('最多 ' + this.normalizedMax() + ' 张').fontSize(12).fontColor('#A6A3A0')
        }
        Button({ type: ButtonType.Circle }) {
          Text('?').fontSize(15).fontWeight(FontWeight.Medium).fontColor('#A6A3A0')
            .width(22).height(22).textAlign(TextAlign.Center)
            .border({ width: 1.5, color: '#85827F' }).borderRadius(11)
        }.width(40).height(40).backgroundColor(Color.Transparent)
          .accessibilityText('图像格式说明')
          .onClick(() => { this.showFormatHelp = !this.showFormatHelp; })
          .bindPopup(this.showFormatHelp, {
            message: '支持 JPEG、PNG、HEIF 及主流 RAW 格式。RAW 保留了更多拍摄时的原始信息，能为色彩、明暗和细节处理提供更大空间，建议优先选择。',
            placement: Placement.Bottom,
            enableArrow: true,
            popupColor: '#FF353436',
            backgroundBlurStyle: BlurStyle.NONE,
            messageOptions: { textColor: '#F2ECE5' },
            width: 300,
            onStateChange: (event) => { this.showFormatHelp = event.isVisible; }
          })
      }.width('100%').padding({ left: 14, right: 14, bottom: 10 })

      if (this.message) {
        Text(this.message).fontSize(13).fontColor('#EFCD97').padding({ left: 14, right: 14, bottom: 8 }).width('100%')
      }

      PhotoPickerComponent({
        pickerOptions: this.options,
        pickerController: this.controller,
        onPickerControllerReady: () => { this.ready = true; },
        onSelect: (uri: string) => { this.handleSelect(uri); },
        onDeselect: (uri: string) => { this.handleDeselect(uri); },
        onSelectedItemsDeleted: (infos: Array<BaseItemInfo>) => { this.handleDeleted(infos); },
        onExceedMaxSelected: (_type: MaxCountType) => {
          this.message = '单次最多选择 ' + this.normalizedMax() + ' 张照片';
        }
      }).width('100%').layoutWeight(1)

      if (this.uris.length > 0 || this.recipeLabel.length > 0) {
        Row({ space: 8 }) {
          if (this.uris.length > 0) {
            Text('已选 ' + this.uris.length + ' 张' +
              (this.selectedRawCount() > 0 ? '（含 ' + this.selectedRawCount() + ' 张 RAW）' : ''))
              .fontSize(13).fontColor('#DDD6CD').flexShrink(0)
          } else {
            Text('最多可选 ' + this.normalizedMax() + ' 张').fontSize(13).fontColor('#9F9991')
              .flexShrink(0)
          }
          if (this.recipeLabel.length > 0) {
            Text('搭配：' + this.recipeLabel).fontSize(12).fontColor('#EFCD97')
              .layoutWeight(1).textAlign(TextAlign.End)
              .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          }
        }.width('100%').padding({ left: 14, right: 14, top: 10, bottom: 12 })
          .backgroundColor('#201F20').border({ width: { top: 0.5 }, color: '#35322F' })
      }
    }.width('100%').height('100%').backgroundColor('#171819')
  }
}
