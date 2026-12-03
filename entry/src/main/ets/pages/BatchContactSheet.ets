import { image } from '@kit.ImageKit';
import { BATCH_MAX_PHOTOS, BatchPhotoState, hasBatchGeometry, hasBatchMaterials } from '../common/BatchRules';
import { EDITOR_CORNER_RADIUS } from '../common/EditorTheme';

@Component
struct BatchContactTile {
  @Prop frameId: string = '';
  @Prop frameIndex: number = 0;
  @Prop active: boolean = false;
  @Prop selected: boolean = false;
  @Prop isRaw: boolean = false;
  @Prop filmLabel: string = '';
  @Prop hasMaterial: boolean = false;
  @Prop exposureEv: number = 0;
  @Prop hasBorder: boolean = false;
  @Prop hasCrop: boolean = false;
  @Prop dirty: boolean = false;
  @Prop exported: boolean = false;
  @Prop failedLoad: boolean = false;
  @Prop batchRevision: number = 0;
  @Prop thumbRevision: number = 0;
  getThumb: (id: string) => image.PixelMap | undefined = () => undefined;
  onCardClick: () => void = () => {};
  onCheckClick: () => void = () => {};

  private thumbPixelMap(): image.PixelMap | undefined {
    if (this.thumbRevision < 0) return undefined;
    return this.getThumb(this.frameId);
  }

  private badgeText(): string {
    const tags: string[] = [];
    if (this.hasMaterial && Math.abs(this.exposureEv) >= 0.05) {
      tags.push((this.exposureEv >= 0 ? '+' : '') + this.exposureEv.toFixed(1));
    }
    if (this.hasBorder) tags.push('框');
    if (this.hasCrop) tags.push('裁');
    if (this.exported && !this.dirty) tags.push('已存');
    return tags.join(' · ');
  }

  build() {
    Column({ space: 6 }) {
      Stack({ alignContent: Alignment.TopEnd }) {
        Stack({ alignContent: Alignment.TopStart }) {
          if (this.thumbPixelMap()) {
            Image(this.thumbPixelMap()).width('100%').height('100%').objectFit(ImageFit.Cover)
              .draggable(false).accessibilityLevel('no')
          } else {
            Stack() {
              Text(this.failedLoad ? '读取失败' : (this.isRaw ? 'RAW 原片' : '加载中'))
                .fontSize(11).fontColor(this.failedLoad ? '#E58C5A' : '#A9A197')
            }.width('100%').height('100%').backgroundColor('#2A292A')
          }

          if (this.isRaw) {
            Text('RAW').fontSize(9).fontWeight(FontWeight.Bold).fontColor('#EFCD97')
              .padding({ left: 5, right: 5, top: 2, bottom: 2 })
              .backgroundColor('#CC141415').borderRadius(4).margin(6)
          }
        }.width('100%').height('100%')

        Button({ type: ButtonType.Normal }) {
          Stack() {
            if (this.selected) {
              Text('✓').fontSize(12).fontWeight(FontWeight.Bold).fontColor('#241C13')
            }
          }.width(22).height(22).borderRadius(11)
            .backgroundColor(this.selected ? '#EFBD70' : '#66171819')
            .border({ width: 1.5, color: this.selected ? '#EFBD70' : '#CCFFFFFF', radius: 11 })
        }.width(34).height(34).padding(0).backgroundColor(Color.Transparent)
          .accessibilityText((this.selected ? '取消选中第 ' : '选中第 ') + (this.frameIndex + 1) + ' 张')
          .onClick(() => this.onCheckClick())
      }.width('100%').height(96).borderRadius(7).clip(true)

      Column({ space: 2 }) {
        Row({ space: 4 }) {
          Text(String(this.frameIndex + 1).padStart(2, '0'))
            .fontSize(11).fontWeight(FontWeight.Bold)
            .fontColor(this.active ? '#EFBD70' : '#CFC8BF')
          if (this.badgeText().length > 0) {
            Text(this.badgeText()).fontSize(10).fontColor('#A8A199')
              .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
          }
        }.width('100%')

        Text(this.hasMaterial ? this.filmLabel : (this.isRaw ? '待选胶片' : '未选胶片'))
          .fontSize(11).fontWeight(FontWeight.Medium)
          .fontColor(this.hasMaterial ? '#EFCD97' : (this.isRaw ? '#E58C5A' : '#9E978F'))
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
      }.width('100%').padding({ left: 2, right: 2 })
    }.width('100%').padding(6).borderRadius(EDITOR_CORNER_RADIUS)
      .backgroundColor(this.selected ? '#2D2821' : (this.active ? '#292829' : '#242325'))
      .border({
        width: this.selected || this.active ? 1.5 : 1,
        color: this.selected ? '#EFBD70' : (this.active ? '#8C7245' : '#3A3736'),
        radius: EDITOR_CORNER_RADIUS
      })
      .onClick(() => this.onCardClick())
  }
}

@Component
export struct BatchContactSheet {
  @Link items: BatchPhotoState[];
  @Prop activeIndex: number = 0;
  @Prop batchRevision: number = 0;
  @Prop thumbRevision: number = 0;
  @Prop wide: boolean = false;
  getThumb: (id: string) => image.PixelMap | undefined = () => undefined;
  stockShortName: (id: string) => string = (id: string) => id;
  onClose: () => void = () => {};
  onJumpToItem: (index: number) => void = () => {};
  onAddMore: () => void = () => {};
  onSyncToSelected: (selectedIndices: number[]) => void = () => {};
  onRemoveSelected: (selectedIndices: number[]) => void = () => {};
  onExportSelected: (selectedIndices: number[]) => void = () => {};
  onVisibleRangeChange: (start: number, end: number) => void = () => {};
  @State private selectedIds: string[] = [];

  private currentSelectedIndices(): number[] {
    const result: number[] = [];
    for (let i = 0; i < this.items.length; i++) {
      if (this.selectedIds.includes(this.items[i].id)) result.push(i);
    }
    return result;
  }

  private toggleId(id: string): void {
    if (this.selectedIds.includes(id)) {
      this.selectedIds = this.selectedIds.filter((item: string) => item !== id);
    } else {
      this.selectedIds = this.selectedIds.concat([id]);
    }
  }

  private allSelected(): boolean {
    return this.items.length > 0 && this.currentSelectedIndices().length === this.items.length;
  }

  private toggleSelectAll(): void {
    if (this.allSelected()) {
      this.selectedIds = [];
    } else {
      this.selectedIds = this.items.map((item: BatchPhotoState) => item.id);
    }
  }

  private unconfiguredRawCount(): number {
    let count = 0;
    for (const item of this.items) {
      if (item.linear && !hasBatchMaterials(item)) count++;
    }
    return count;
  }

  private allIndices(): number[] {
    const all: number[] = [];
    for (let i = 0; i < this.items.length; i++) all.push(i);
    return all;
  }

  private otherIndices(): number[] {
    const others: number[] = [];
    for (let i = 0; i < this.items.length; i++) {
      if (i !== this.activeIndex) others.push(i);
    }
    return others;
  }

  build() {
    Column() {
      Row({ space: 8 }) {
        Button('返回编辑', { type: ButtonType.Normal })
          .height(34).padding({ left: 12, right: 12 }).borderRadius(EDITOR_CORNER_RADIUS)
          .backgroundColor('#2A2929').fontColor('#F2ECE5').fontSize(13)
          .onClick(() => this.onClose())
        Text('印样总览 (' + this.items.length + ')').fontSize(17).fontWeight(FontWeight.Bold)
          .fontColor('#F2ECE5').layoutWeight(1).textAlign(TextAlign.Center)
        Button(this.allSelected() ? '取消全选' : '全选', { type: ButtonType.Normal })
          .height(34).padding({ left: 12, right: 12 }).borderRadius(EDITOR_CORNER_RADIUS)
          .backgroundColor(Color.Transparent).fontColor('#EFBD70').fontSize(14)
          .onClick(() => this.toggleSelectAll())
      }.width('100%').height(54).padding({ left: 14, right: 14 })

      List({ space: 8 }) {
        ForEach(this.items, (item: BatchPhotoState, index: number) => {
          ListItem() {
            BatchContactTile({
              frameId: item.id,
              frameIndex: index,
              active: index === this.activeIndex,
              selected: this.selectedIds.includes(item.id),
              isRaw: item.linear,
              filmLabel: item.film ? this.stockShortName(item.film) : '',
              hasMaterial: hasBatchMaterials(item),
              exposureEv: item.values[0],
              hasBorder: item.borderId.length > 0,
              hasCrop: hasBatchGeometry(item) || item.pendingCropRatio.length > 0,
              dirty: item.dirty,
              exported: item.exported,
              failedLoad: item.failedLoad,
              batchRevision: this.batchRevision,
              thumbRevision: this.thumbRevision,
              getThumb: this.getThumb,
              onCardClick: () => {
                if (this.currentSelectedIndices().length > 0) this.toggleId(item.id);
                else this.onJumpToItem(index);
              },
              onCheckClick: () => this.toggleId(item.id)
            })
          }.id('contact-tile-' + index)
        }, (item: BatchPhotoState) => item.id)
      }.lanes(this.wide ? 4 : 3, 8).layoutWeight(1).width('100%')
        .padding({ left: 12, right: 12, top: 6, bottom: 12 })
        .onScrollIndex((start: number, end: number) => {
          const maxIdx = this.items.length - 1;
          if (maxIdx < 0) return;
          const clampedStart = Math.max(0, Math.min(start, maxIdx));
          const clampedEnd = Math.max(clampedStart, Math.min(end, maxIdx));
          this.onVisibleRangeChange(clampedStart, clampedEnd);
        })

      Column({ space: 10 }) {
        Row() {
          Text(this.currentSelectedIndices().length > 0
            ? '已选 ' + this.currentSelectedIndices().length + ' 张'
            : '点按照片查看编辑 · 勾选右上角可多选')
            .fontSize(12).fontColor('#C8BEB2').layoutWeight(1)
          if (this.unconfiguredRawCount() > 0) {
            Text(this.unconfiguredRawCount() + ' 张 RAW 未选胶片').fontSize(12).fontColor('#E58C5A')
          }
        }.width('100%')

        Row({ space: 8 }) {
          if (this.currentSelectedIndices().length > 0) {
            Button('应用当前设置', { type: ButtonType.Normal })
              .layoutWeight(1).height(40).borderRadius(EDITOR_CORNER_RADIUS)
              .backgroundColor('#302F30').fontColor('#F2ECE5').fontSize(13)
              .onClick(() => this.onSyncToSelected(this.currentSelectedIndices()))
            Button('移出 (' + this.currentSelectedIndices().length + ')', { type: ButtonType.Normal })
              .height(40).padding({ left: 14, right: 14 }).borderRadius(EDITOR_CORNER_RADIUS)
              .backgroundColor('#342828').fontColor('#E69A8D').fontSize(13)
              .onClick(() => {
                const indices = this.currentSelectedIndices();
                this.selectedIds = [];
                this.onRemoveSelected(indices);
              })
            Button('导出已选 (' + this.currentSelectedIndices().length + ')', { type: ButtonType.Normal })
              .layoutWeight(1.1).height(40).borderRadius(EDITOR_CORNER_RADIUS)
              .backgroundColor('#EFBD70').fontColor('#32271D').fontSize(13).fontWeight(FontWeight.Medium)
              .onClick(() => this.onExportSelected(this.currentSelectedIndices()))
          } else {
            if (this.items.length < BATCH_MAX_PHOTOS) {
              Button('添加照片', { type: ButtonType.Normal })
                .height(40).padding({ left: 14, right: 14 }).borderRadius(EDITOR_CORNER_RADIUS)
                .backgroundColor('#302F30').fontColor('#F2ECE5').fontSize(13)
                .onClick(() => this.onAddMore())
            }
            if (this.items.length > 1) {
              Button('应用至同组', { type: ButtonType.Normal })
                .layoutWeight(1).height(40).borderRadius(EDITOR_CORNER_RADIUS)
                .backgroundColor('#302F30').fontColor('#F2ECE5').fontSize(13)
                .onClick(() => this.onSyncToSelected(this.otherIndices()))
            }
            Button('导出全部', { type: ButtonType.Normal })
              .layoutWeight(1.1).height(40).borderRadius(EDITOR_CORNER_RADIUS)
              .backgroundColor('#EFBD70').fontColor('#32271D').fontSize(13).fontWeight(FontWeight.Medium)
              .onClick(() => this.onExportSelected(this.allIndices()))
          }
        }.width('100%')
      }.width('100%').padding({ left: 14, right: 14, top: 10, bottom: 16 })
        .backgroundColor('#201F20').border({ width: { top: 0.5 }, color: '#35322F' })
    }.width('100%').height('100%').backgroundColor('#171819').id('batch-contact-sheet')
  }
}
