import { common } from '@kit.AbilityKit';
import { productViewManager } from '@kit.AppGalleryKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { AppUpdateService } from '../common/AppUpdateService';
import { AppLog } from '../common/AppLog';
import {
  hasReleaseNotesContent,
  RELEASE_NOTES_DOC,
  ReleaseNotesDocument,
  ReleaseNoteSection,
  ReleaseNoteVersionTab
} from '../common/ReleaseNotes';
import {
  canOpenUpdatePrompt,
  computeReleaseNotesLayout,
  filterReleaseNoteSectionIds,
  ReleaseNotesLayout,
  resolveDefaultReleaseNoteVersionId,
  resolveSelectedReleaseNoteVersionId,
  resolveStartupUpdateAction
} from '../common/ReleaseNotesRules';

function resolveReleaseNoteMedia(name?: string): Resource | undefined {
  switch (name) {
    case 'release_note_01_home':
      return $r('app.media.release_note_01_home');
    case 'release_note_02_adjust':
      return $r('app.media.release_note_02_adjust');
    case 'release_note_03_border':
      return $r('app.media.release_note_03_border');
    case 'release_note_04_pager':
      return $r('app.media.release_note_04_pager');
    case 'release_note_05_quality':
      return $r('app.media.release_note_05_quality');
    case 'release_note_06_batch':
      return $r('app.media.release_note_06_batch');
    case 'release_note_07_tone':
      return $r('app.media.release_note_07_tone');
    default:
      return undefined;
  }
}

@CustomDialog
struct UpdatePrompt {
  controller: CustomDialogController;
  onLater: () => boolean = () => true;
  onStore: () => void = () => {};
  onDismiss: () => void = () => {};
  @State private error: string = '';

  build() {
    Column({space: 14}) {
      Text('发现新版本').fontSize(20).fontWeight(FontWeight.Medium).fontColor('#F2ECE5')
        .width('100%').textAlign(TextAlign.Center)
      Text('前往应用商店更新 SpektraLab。').fontSize(14).lineHeight(22).fontColor('#C8BEB2')
        .width('100%').textAlign(TextAlign.Center)
      if (this.error) { Text(this.error).fontSize(14).fontColor('#EFBD70').width('100%') }
      Row({space: 10}) {
        Button('稍后', {type: ButtonType.Normal})
          .width(96).height(46).borderRadius(12).fontSize(16)
          .backgroundColor('#343233').fontColor('#ECE5DC').id('update-later')
          .onClick(() => {
            if (this.onLater()) {
              this.controller.close();
              this.onDismiss();
            } else {
              this.error = '提醒设置保存失败，请重试';
            }
          })
        Button('前往应用商店', {type: ButtonType.Normal})
          .layoutWeight(1).height(46).borderRadius(12).fontSize(16)
          .backgroundColor('#EFBD70').fontColor('#32271D').id('update-store')
          .onClick(() => { this.onStore(); })
      }.width('100%').margin({top: 10})
    }.width(340).padding(22).borderRadius(16).backgroundColor('#242426')
      .border({width: 0.5, color: '#50473F'}).id('update-prompt')
  }
}

@CustomDialog
struct ReleaseNotesDialog {
  controller: CustomDialogController;
  onDismiss: () => void = () => {};
  @StorageProp('darkroomWindowWidth') private windowWidth: number = 1260;
  @StorageProp('darkroomWindowHeight') private windowHeight: number = 2720;
  @StorageProp('darkroomTop') private topInset: number = 0;
  @StorageProp('darkroomBottom') private bottomInset: number = 0;
  @StorageProp('darkroomLeft') private leftInset: number = 0;
  @StorageProp('darkroomRight') private rightInset: number = 0;
  private readonly doc: ReleaseNotesDocument = RELEASE_NOTES_DOC;
  private readonly contentScroller: Scroller = new Scroller();
  @State private selectedVersionId: string = resolveDefaultReleaseNoteVersionId(
    RELEASE_NOTES_DOC.versions.map((item: ReleaseNoteVersionTab) => item.id)
  );

  private activeVersionId(): string {
    return resolveSelectedReleaseNoteVersionId(
      this.selectedVersionId,
      this.doc.versions.map((item: ReleaseNoteVersionTab) => item.id)
    );
  }

  private visibleSections(): ReleaseNoteSection[] {
    const activeId = this.activeVersionId();
    const tab = this.doc.versions.find((item: ReleaseNoteVersionTab) => item.id === activeId);
    const allIds = this.doc.sections.map((section: ReleaseNoteSection) => section.id);
    const matchedIds = filterReleaseNoteSectionIds(tab ? tab.sectionIds : [], allIds);
    const result: ReleaseNoteSection[] = [];
    for (let i = 0; i < matchedIds.length; i++) {
      const target = this.doc.sections.find((section: ReleaseNoteSection) => section.id === matchedIds[i]);
      if (target) {
        result.push(target);
      }
    }
    return result;
  }

  private selectVersion(versionId: string): void {
    const nextId = resolveSelectedReleaseNoteVersionId(
      versionId,
      this.doc.versions.map((item: ReleaseNoteVersionTab) => item.id)
    );
    if (nextId !== this.selectedVersionId) {
      this.selectedVersionId = nextId;
    }
    this.contentScroller.scrollEdge(Edge.Top);
  }

  private layoutMetrics(): ReleaseNotesLayout {
    const ui = this.getUIContext();
    return computeReleaseNotesLayout(
      ui.px2vp(this.windowWidth),
      ui.px2vp(this.windowHeight),
      ui.px2vp(this.topInset),
      ui.px2vp(this.bottomInset),
      ui.px2vp(this.leftInset),
      ui.px2vp(this.rightInset)
    );
  }

  @Builder
  mediaCard(media: Resource, ratio: number, caption: string, alt: string | undefined, compact: boolean) {
    Column({space: 8}) {
      if (ratio >= 1.0) {
        Column() {
          Image(media)
            .width('100%')
            .aspectRatio(ratio)
            .objectFit(ImageFit.Cover)
            .draggable(false)
            .accessibilityText(alt ? alt : caption)
        }
        .width('100%')
        .borderRadius(12)
        .clip(true)
        .backgroundColor('#141416')
        .border({width: 0.5, color: '#3E3934', radius: 12})
      } else {
        Stack({alignContent: Alignment.Center}) {
          Column() {
            Image(media)
              .height('100%')
              .aspectRatio(ratio)
              .objectFit(ImageFit.Cover)
              .draggable(false)
              .accessibilityText(alt ? alt : caption)
          }
          .height('100%')
          .borderRadius(10)
          .clip(true)
          .border({width: 0.5, color: '#4B443C', radius: 10})
          .shadow({radius: 18, color: '#66000000', offsetX: 0, offsetY: 6})
        }
        .width('100%')
        .height(compact ? 210 : 284)
        .padding({top: 10, bottom: 10, left: 12, right: 12})
        .borderRadius(12)
        .clip(true)
        .backgroundColor('#141416')
        .border({width: 0.5, color: '#3B3631', radius: 12})
      }

      if (caption) {
        Text(caption)
          .fontSize(12)
          .lineHeight(18)
          .fontColor('#9A9389')
          .width('100%')
      }
    }.width('100%').alignItems(HorizontalAlign.Start)
  }

  @Builder
  sectionItem(section: ReleaseNoteSection, index: number, total: number, compact: boolean) {
    Column({space: 10}) {
      if (section.image && resolveReleaseNoteMedia(section.image)) {
        this.mediaCard(
          resolveReleaseNoteMedia(section.image) as Resource,
          section.imageRatio,
          section.imageCaption,
          section.imageAlt,
          compact
        )
      }

      Row({space: 8}) {
        if (section.badge) {
          Text(section.badge)
            .fontSize(11)
            .fontWeight(FontWeight.Medium)
            .fontColor('#EFBD70')
            .padding({left: 9, right: 9, top: 3, bottom: 3})
            .borderRadius(99)
            .backgroundColor('#2E271E')
            .border({width: 0.5, color: '#584834', radius: 99})
        }
      }.width('100%').margin({top: 2})

      Text(section.title)
        .fontSize(17)
        .fontWeight(FontWeight.Medium)
        .lineHeight(24)
        .fontColor('#F2ECE5')
        .width('100%')

      if (section.summary) {
        Text(section.summary)
          .fontSize(14)
          .lineHeight(22)
          .fontColor('#CBC4BA')
          .width('100%')
      }

      if (section.bullets && section.bullets.length > 0) {
        Column({space: 7}) {
          ForEach(section.bullets, (bullet: string, bulletIndex: number) => {
            Row({space: 8}) {
              Column() {}
                .width(4)
                .height(4)
                .borderRadius(2)
                .backgroundColor('#EFBD70')
                .margin({top: 9})
              Text(bullet)
                .fontSize(14)
                .lineHeight(22)
                .fontColor('#CBC4BA')
                .layoutWeight(1)
            }.width('100%').alignItems(VerticalAlign.Top)
          }, (bullet: string, bulletIndex: number) => section.id + '-b-' + bulletIndex)
        }.width('100%').alignItems(HorizontalAlign.Start)
      }

      if (index < total - 1) {
        Divider().color('#343336').strokeWidth(0.5).margin({top: 8})
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .id('release-note-section-' + section.id)
  }

  build() {
    Column() {
      Column({space: this.layoutMetrics().compact ? 4 : 6}) {
        if (this.doc.subtitle) {
          Text(this.doc.subtitle)
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor('#EFBD70')
            .padding({left: 10, right: 10, top: 3, bottom: 3})
            .borderRadius(99)
            .backgroundColor('#2E271E')
            .border({width: 0.5, color: '#584834', radius: 99})
            .id('release-notes-subtitle')
        }
        Text(this.doc.title)
          .fontSize(this.layoutMetrics().compact ? 19 : 22)
          .fontWeight(FontWeight.Bold)
          .lineHeight(this.layoutMetrics().compact ? 25 : 29)
          .fontColor('#F2ECE5')
          .width('100%')
          .id('release-notes-title')

        if (this.doc.versions.length > 0) {
          Scroll() {
            Row({space: 8}) {
              ForEach(this.doc.versions, (tab: ReleaseNoteVersionTab) => {
                Button(tab.version, {type: ButtonType.Normal})
                  .height(this.layoutMetrics().compact ? 30 : 34)
                  .padding({left: 13, right: 13})
                  .borderRadius(99)
                  .fontSize(this.layoutMetrics().compact ? 12 : 13)
                  .fontWeight(this.activeVersionId() === tab.id ? FontWeight.Medium : FontWeight.Regular)
                  .backgroundColor(this.activeVersionId() === tab.id ? '#EFBD70' : '#2B2A2D')
                  .fontColor(this.activeVersionId() === tab.id ? '#32271D' : '#CBC4BA')
                  .border({
                    width: 0.5,
                    color: this.activeVersionId() === tab.id ? '#EFBD70' : '#46413B',
                    radius: 99
                  })
                  .id('release-notes-version-' + tab.id)
                  .onClick(() => {
                    this.selectVersion(tab.id);
                  })
              }, (tab: ReleaseNoteVersionTab) => tab.id)
            }
            .padding({top: 2, bottom: 2})
          }
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
          .width('100%')
          .margin({top: this.layoutMetrics().compact ? 4 : 6})
          .id('release-notes-version-bar')
        }
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .padding({
        left: 20,
        right: 20,
        top: this.layoutMetrics().compact ? 14 : 18,
        bottom: this.layoutMetrics().compact ? 10 : 12
      })

      Divider().color('#3B393D').strokeWidth(0.5)

      Scroll(this.contentScroller) {
        Column({space: 20}) {
          if (this.doc.lead && this.activeVersionId() === resolveDefaultReleaseNoteVersionId(
            this.doc.versions.map((item: ReleaseNoteVersionTab) => item.id)
          )) {
            Text(this.doc.lead)
              .fontSize(14)
              .lineHeight(22)
              .fontColor('#BFB8AE')
              .width('100%')
              .id('release-notes-lead')
          }

          ForEach(this.visibleSections(), (section: ReleaseNoteSection, index: number) => {
            this.sectionItem(section, index, this.visibleSections().length, this.layoutMetrics().compact)
          }, (section: ReleaseNoteSection) => this.activeVersionId() + '-' + section.id)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .padding({left: 20, right: 20, top: 16, bottom: 22})
      }
      .width('100%')
      .constraintSize({maxHeight: this.layoutMetrics().scrollMaxHeightVp})
      .scrollBar(BarState.Auto)
      .scrollBarColor('#6A6258')
      .edgeEffect(EdgeEffect.Spring)
      .id('release-notes-scroll')

      Divider().color('#3B393D').strokeWidth(0.5)

      Column() {
        Button(this.doc.confirmLabel, {type: ButtonType.Normal})
          .width('100%')
          .height(this.layoutMetrics().compact ? 42 : 46)
          .borderRadius(12)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .backgroundColor('#EFBD70')
          .fontColor('#32271D')
          .id('release-notes-close')
          .onClick(() => {
            this.controller.close();
            this.onDismiss();
          })
      }
      .width('100%')
      .padding({
        left: 20,
        right: 20,
        top: this.layoutMetrics().compact ? 12 : 14,
        bottom: this.layoutMetrics().compact ? 14 : 18
      })
    }
    .width(this.layoutMetrics().dialogWidthVp)
    .constraintSize({maxHeight: this.layoutMetrics().maxDialogHeightVp})
    .borderRadius(20)
    .clip(true)
    .backgroundColor('#202022')
    .border({width: 0.5, color: '#50473F', radius: 20})
    .shadow({radius: 36, color: '#99000000', offsetX: 0, offsetY: 14})
    .id('release-notes-dialog')
  }
}

@Component
export struct AppUpdates {
  controls: boolean = false;
  @Prop @Watch('automaticCheck') ready: boolean = false;
  @State private checking: boolean = false;
  @State private message: string = '';
  private active: boolean = false;
  private checkRevision: number = 0;
  private releaseNotesOpen: boolean = false;
  private releaseNotesAuto: boolean = false;
  private releaseNotesPersisted: boolean = false;
  private updatePromptOpen: boolean = false;
  private prompt: CustomDialogController = new CustomDialogController({
    builder: UpdatePrompt({
      onLater: () => this.later(),
      onStore: () => this.openStore(),
      onDismiss: () => this.handleUpdatePromptDismiss()
    }),
    cancel: () => this.handleUpdatePromptDismiss(),
    customStyle: true,
    alignment: DialogAlignment.Center,
    autoCancel: false,
    maskColor: '#99000000'
  });
  private notes: CustomDialogController = new CustomDialogController({
    builder: ReleaseNotesDialog({
      onDismiss: () => this.handleReleaseNotesDismiss()
    }),
    cancel: () => this.handleReleaseNotesDismiss(),
    customStyle: true,
    alignment: DialogAlignment.Center,
    autoCancel: true,
    maskColor: '#B3000000'
  });

  aboutToAppear(): void { this.active = true; this.automaticCheck(); }

  aboutToDisappear(): void {
    this.active = false;
    this.stopCheck();
    if (this.updatePromptOpen) {
      this.updatePromptOpen = false;
      this.prompt.close();
    }
    if (this.releaseNotesOpen) {
      this.releaseNotesOpen = false;
      AppStorage.setOrCreate('releaseNotesDialogOpen', false);
      this.notes.close();
    }
  }

  private stopCheck(): void {
    this.checkRevision++;
    this.checking = false;
  }

  private context(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext;
  }

  private handleUpdatePromptDismiss(): void {
    this.updatePromptOpen = false;
  }

  private handleReleaseNotesDismiss(): void {
    const wasAuto = this.releaseNotesAuto;
    this.releaseNotesOpen = false;
    this.releaseNotesAuto = false;
    AppStorage.setOrCreate('releaseNotesDialogOpen', false);
    if (wasAuto && !this.releaseNotesPersisted) {
      this.releaseNotesPersisted = AppUpdateService.markReleaseNotesSeen(this.context());
    }
    if (wasAuto && this.active && this.ready && !this.controls) {
      this.automaticCheck();
    }
  }

  private openReleaseNotes(automatic: boolean): void {
    if (this.releaseNotesOpen || this.updatePromptOpen) return;
    if (!hasReleaseNotesContent()) return;
    this.releaseNotesOpen = true;
    this.releaseNotesAuto = automatic;
    AppStorage.setOrCreate('releaseNotesDialogOpen', true);
    if (automatic) {
      this.releaseNotesPersisted = AppUpdateService.markReleaseNotesSeen(this.context());
    }
    this.notes.open();
    AppLog.record('release notes dialog opened ' + (automatic ? 'automatic' : 'manual'));
  }

  private automaticCheck(): void {
    if (this.controls || !this.active || !this.ready) return;
    const page = this.getUIContext().getRouter().getState().name;
    if (page !== 'Index') return;

    let shouldShowNotes = false;
    if (!AppUpdateService.releaseNotesAttempted) {
      try {
        shouldShowNotes = AppUpdateService.shouldAutoShowReleaseNotes(this.context(), hasReleaseNotesContent());
      } catch (err) {
        AppLog.failure('release notes check', err as BusinessError);
        shouldShowNotes = false;
      }
      if (!shouldShowNotes) {
        AppUpdateService.releaseNotesAttempted = true;
      }
    }

    const action = resolveStartupUpdateAction(
      shouldShowNotes,
      AppUpdateService.releaseNotesAttempted,
      AppUpdateService.automaticAttempted,
      this.updatePromptOpen,
      this.releaseNotesOpen
    );

    if (action === 'releaseNotes') {
      AppUpdateService.releaseNotesAttempted = true;
      this.openReleaseNotes(true);
      return;
    }

    if (action === 'checkUpdate') {
      AppUpdateService.automaticAttempted = true;
      this.check(false);
    }
  }

  private async check(manual: boolean): Promise<void> {
    if (this.checking) return;
    const revision = ++this.checkRevision;
    this.checking = true;
    this.message = '';
    try {
      if (!manual && !AppUpdateService.automaticAllowed(this.context())) return;
      const available = await AppUpdateService.hasUpdate(this.context());
      const page = this.getUIContext().getRouter().getState().name;
      if (!this.active || revision !== this.checkRevision ||
        (manual ? page !== 'Settings' : page !== 'Index' || !this.ready)) return;
      if (available) {
        if (!canOpenUpdatePrompt(manual, this.releaseNotesOpen, this.updatePromptOpen)) return;
        this.updatePromptOpen = true;
        this.prompt.open();
        AppLog.record('update prompt opened ' + (manual ? 'manual' : 'automatic'));
      } else if (manual) this.message = '当前已是最新版本';
    } catch (err) {
      if (revision !== this.checkRevision) return;
      AppLog.failure('update check', err as BusinessError);
      if (manual) this.message = '检查更新失败，请稍后重试';
    } finally { if (revision === this.checkRevision) this.checking = false; }
  }

  private later(): boolean {
    try { AppUpdateService.defer(this.context()); return true; }
    catch (err) { AppLog.failure('update snooze', err as BusinessError); return false; }
  }

  private openStore(): void {
    try {
      productViewManager.loadProduct(this.context(), {parameters: {bundleName: AppUpdateService.bundleName()}}, {
        onAppear: () => {
          this.updatePromptOpen = false;
          this.prompt.close();
          AppLog.record('update store opened');
        },
        onError: (err: BusinessError) => {
          AppLog.failure('update store', err);
          this.getUIContext().getPromptAction().showToast({message: '应用商店打开失败，请稍后重试'});
        }
      });
    } catch (err) {
      AppLog.failure('update store', err as BusinessError);
      this.getUIContext().getPromptAction().showToast({message: '应用商店打开失败，请稍后重试'});
    }
  }

  build() {
    if (this.controls) {
      Column({space: 12}) {
        Row({space: 10}) {
          Button(this.checking ? '取消检查' : '检查更新', {type: ButtonType.Normal})
            .height(44).borderRadius(10).fontSize(16).backgroundColor('#303032').fontColor('#ECEAE5')
            .id('check-updates').onClick(() => { if (this.checking) this.stopCheck(); else this.check(true); })
          Button(RELEASE_NOTES_DOC.entryButtonLabel, {type: ButtonType.Normal})
            .height(44).borderRadius(10).fontSize(16).backgroundColor('#303032').fontColor('#ECEAE5')
            .id('show-release-notes').onClick(() => { this.openReleaseNotes(false); })
        }.width('100%')
        if (this.message) { Text(this.message).fontSize(14).fontColor('#C8BEB2').width('100%') }
      }.width('100%').alignItems(HorizontalAlign.Start)
    }
  }
}
