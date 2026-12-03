import { image } from '@kit.ImageKit';
import { BATCH_MAX_PHOTOS, BatchPhotoState, hasBatchMaterials } from '../common/BatchRules';
import { EDITOR_CORNER_RADIUS } from '../common/EditorTheme';

@Component
struct BatchFilmstripTile {
  @Prop frameId: string = '';
  @Prop frameIndex: number = 0;
  @Prop active: boolean = false;
  @Prop isRaw: boolean = false;
  @Prop needsMaterial: boolean = false;
  @Prop dirty: boolean = false;
  @Prop exported: boolean = false;
  @Prop failedLoad: boolean = false;
  @Prop batchRevision: number = 0;
  @Prop thumbRevision: number = 0;
  @Prop disabled: boolean = false;
  getThumb: (id: string) => image.PixelMap | undefined = () => undefined;
  onSelect: () => void = () => {};
  onSync: () => void = () => {};
  onReset: () => void = () => {};
  onRemove: () => void = () => {};

  private statusDotColor(): string {
    if (this.failedLoad || this.needsMaterial) return '#E58C5A';
    if (this.exported && !this.dirty) return '#7BC987';
    if (this.dirty) return '#EFBD70';
    return '';
  }

  private thumbPixelMap(): image.PixelMap | undefined {
    if (this.thumbRevision < 0) return undefined;
    return this.getThumb(this.frameId);
  }

  @Builder
  contextMenu() {
    Menu() {
      MenuItem({ content: '应用此张设置至同组' }).contentFontColor('#F2ECE5')
        .enabled(!this.disabled)
        .onClick(() => this.onSync())
      MenuItem({ content: '重置此张调整' }).contentFontColor('#F2ECE5')
        .enabled(!this.disabled)
        .onClick(() => this.onReset())
      MenuItem({ content: '移出本组' }).contentFontColor('#E69A8D')
        .enabled(!this.disabled)
        .onClick(() => this.onRemove())
    }.backgroundColor('#292829').radius(EDITOR_CORNER_RADIUS)
      .border({ width: 0.5, color: '#50473F', radius: EDITOR_CORNER_RADIUS })
  }

  build() {
    Stack({ alignContent: Alignment.BottomStart }) {
      if (this.thumbPixelMap()) {
        Image(this.thumbPixelMap()).width('100%').height('100%').objectFit(ImageFit.Cover)
          .draggable(false).accessibilityLevel('no')
      } else {
        Stack() {
          Text(this.isRaw ? 'RAW' : '···').fontSize(9).fontWeight(FontWeight.Bold)
            .fontColor(this.failedLoad ? '#E58C5A' : '#A9A197')
        }.width('100%').height('100%').backgroundColor('#2A292A')
      }
      Text(String(this.frameIndex + 1).padStart(2, '0'))
        .fontSize(9).fontWeight(FontWeight.Bold).fontColor('#F2ECE5')
        .padding({ left: 3, right: 3, top: 1, bottom: 1 })
        .backgroundColor('#99141313').borderRadius(3).margin(2)
      if (this.statusDotColor().length > 0) {
        Circle().width(6).height(6).fill(this.statusDotColor())
          .position({ x: 31, y: 3 })
      }
    }.width(40).height(42).borderRadius(6).clip(true)
      .border({ width: this.active ? 1.5 : 1, color: this.active ? '#EFBD70' : '#3C3A38', radius: 6 })
      .scale({ x: this.active ? 1 : 0.96, y: this.active ? 1 : 0.96 })
      .accessibilityRole(AccessibilityRoleType.BUTTON)
      .accessibilityText('第 ' + (this.frameIndex + 1) + ' 张照片' + (this.active ? '，当前预览' : ''))
      .onClick(() => { if (!this.disabled) this.onSelect(); })
      .bindContextMenu(this.contextMenu, ResponseType.LongPress, {
        backgroundColor: '#292829', backgroundBlurStyle: BlurStyle.NONE
      })
  }
}

@Component
export struct BatchFilmstrip {
  @Link items: BatchPhotoState[];
  @Prop @Watch('onActiveChanged') activeIndex: number = 0;
  @Prop syncAll: boolean = true;
  @Prop batchRevision: number = 0;
  @Prop thumbRevision: number = 0;
  @Prop disabled: boolean = false;
  getThumb: (id: string) => image.PixelMap | undefined = () => undefined;
  onSelect: (index: number) => void = () => {};
  onOpenOverview: () => void = () => {};
  onAddMore: () => void = () => {};
  onOpenSyncSheet: (sourceIndex: number) => void = () => {};
  onResetItem: (index: number) => void = () => {};
  onRemoveItem: (index: number) => void = () => {};
  onVisibleRangeChange: (start: number, end: number) => void = () => {};
  private readonly scroller: Scroller = new Scroller();

  private onActiveChanged(): void {
    if (this.activeIndex >= 0 && this.activeIndex < this.items.length) {
      this.scroller.scrollToIndex(this.activeIndex, true, ScrollAlign.CENTER);
    }
  }

  @Builder
  overviewIcon() {
    Column({ space: 2 }) {
      Row({ space: 2 }) {
        Rect().width(5).height(5).radius(1).fill('#E8DFD3')
        Rect().width(5).height(5).radius(1).fill('#E8DFD3')
      }
      Row({ space: 2 }) {
        Rect().width(5).height(5).radius(1).fill('#E8DFD3')
        Rect().width(5).height(5).radius(1).fill('#E8DFD3')
      }
    }
  }

  build() {
    Row({ space: 6 }) {
      Button({ type: ButtonType.Normal }) {
        Column({ space: 3 }) {
          this.overviewIcon()
          Text('总览').fontSize(9).fontColor('#E8DFD3')
        }
      }.width(36).height(42).padding(0).borderRadius(7).backgroundColor('#282728')
        .border({ width: 1, color: '#3A3836', radius: 7 })
        .enabled(!this.disabled).accessibilityText('打开印样总览')
        .onClick(() => this.onOpenOverview())

      List({ space: 6, scroller: this.scroller }) {
        ForEach(this.items, (item: BatchPhotoState, index: number) => {
          ListItem() {
            BatchFilmstripTile({
              frameId: item.id,
              frameIndex: index,
              active: index === this.activeIndex,
              isRaw: item.linear,
              needsMaterial: item.linear && !hasBatchMaterials(item),
              dirty: item.dirty,
              exported: item.exported,
              failedLoad: item.failedLoad,
              batchRevision: this.batchRevision,
              thumbRevision: this.thumbRevision,
              disabled: this.disabled,
              getThumb: this.getThumb,
              onSelect: () => this.onSelect(index),
              onSync: () => this.onOpenSyncSheet(index),
              onReset: () => this.onResetItem(index),
              onRemove: () => this.onRemoveItem(index)
            })
          }.id('filmstrip-tile-' + index)
        }, (item: BatchPhotoState) => item.id)

        if (this.items.length < BATCH_MAX_PHOTOS) {
          ListItem() {
            Button('+', { type: ButtonType.Normal })
              .width(34).height(42).padding(0).borderRadius(6).fontSize(18).fontColor('#C8BEB2')
              .backgroundColor('#252425').border({ width: 1, color: '#5B5650', radius: 6, style: BorderStyle.Dashed })
              .enabled(!this.disabled).accessibilityText('添加更多照片到当前组')
              .onClick(() => this.onAddMore())
          }.id('filmstrip-add-button')
        }
      }.listDirection(Axis.Horizontal).layoutWeight(1).height(42).scrollBar(BarState.Off)
        .alignListItem(ListItemAlign.Center)
        .onScrollIndex((start: number, end: number) => {
          const maxIdx = this.items.length - 1;
          if (maxIdx < 0) return;
          const clampedStart = Math.max(0, Math.min(start, maxIdx));
          const clampedEnd = Math.max(clampedStart, Math.min(end, maxIdx));
          this.onVisibleRangeChange(clampedStart, clampedEnd);
        })
    }.width('100%').height(54).padding({ left: 8, right: 8 })
      .borderRadius(EDITOR_CORNER_RADIUS)
      .backgroundColor(this.syncAll ? '#221F1B' : '#1E1D1E')
      .border({ width: 1, color: this.syncAll ? '#7A633C' : '#302E2C', radius: EDITOR_CORNER_RADIUS })
      .id('batch-filmstrip')
  }
}
