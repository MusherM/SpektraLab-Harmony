import { BatchAlbumTargets } from '../common/BatchAlbumTargets';
import { AppLog } from '../common/AppLog';
import { REFRESH_DARKROOM_WINDOW_METRICS } from '../common/CreditsRules';
import { normalizeExportQuality } from '../common/ExportQuality';
import { UIAbility, Want } from '@kit.AbilityKit';
import BuildProfile from 'BuildProfile';
import { fileIo as fs } from '@kit.CoreFileKit';
import { preferences } from '@kit.ArkData';
import { window } from '@kit.ArkUI';

export default class EntryAbility extends UIAbility {
  private refreshWindowMetrics?: () => void;

  onForeground(): void { AppStorage.setOrCreate('appInForeground', true); }

  onBackground(): void { AppStorage.setOrCreate('appInForeground', false); }

  onCreate(want: Want): void {
    // A killed batch can leave encoded files in our private cache.
    try {
      const retained = new BatchAlbumTargets(this.context).retainedStages();
      for (const name of fs.listFileSync(this.context.cacheDir)) {
        if (!retained.includes(this.context.cacheDir + '/' + name) && /^batch-stage-[0-9a-fA-F-]{36}\.(jpg|png|heic)$/.test(name)) {
          fs.unlinkSync(this.context.cacheDir + '/' + name);
        }
      }
    } catch (_) {}
    if (BuildProfile.DEBUG) {
      AppStorage.setOrCreate('updatePreviewAvailable', want.parameters?.['updatePreview'] === 'available');
      AppStorage.setOrCreate('releaseNotesPreviewReset', want.parameters?.['releaseNotesPreview'] === 'reset');
    }
  }

  async onWindowStageCreate(stage: window.WindowStage): Promise<void> {
    AppLog.start(this.context.filesDir);
    try {
      const settings = preferences.getPreferencesSync(this.context, {name: 'settings'});
      const format = settings.getSync('exportFormat', 'JPEG') as string;
      AppStorage.setOrCreate('exportFormat', ['JPEG', 'PNG', 'HEIF'].includes(format) ? format : 'JPEG');
      const quality = settings.getSync('exportQuality', 'HIGH') as string;
      AppStorage.setOrCreate('exportQuality', normalizeExportQuality(quality));
    } catch (_) {
      AppStorage.setOrCreate('exportFormat', 'JPEG');
      AppStorage.setOrCreate('exportQuality', 'HIGH');
    }
    const main = stage.getMainWindowSync();
    try {
      await main.setWindowLayoutFullScreen(true);
      const safeInsets = (): void => {
        if (AppStorage.get<boolean>('creditsImmersive') === true) return;
        const rect = main.getWindowProperties().windowRect;
        AppStorage.setOrCreate('darkroomWindowWidth', rect.width);
        AppStorage.setOrCreate('darkroomWindowHeight', rect.height);
        const system = main.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM);
        const gesture = main.getWindowAvoidArea(window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR);
        AppStorage.setOrCreate('darkroomTop', system.topRect.height);
        AppStorage.setOrCreate('darkroomBottom', Math.max(gesture.bottomRect.height, system.bottomRect.height));
        AppStorage.setOrCreate('darkroomLeft', system.leftRect.width);
        AppStorage.setOrCreate('darkroomRight', system.rightRect.width);
      };
      safeInsets();
      main.on('avoidAreaChange', safeInsets);
      main.on('windowSizeChange', safeInsets);
      this.refreshWindowMetrics = safeInsets;
      this.context.eventHub.on(REFRESH_DARKROOM_WINDOW_METRICS, safeInsets);
      await main.setWindowSystemBarProperties({ statusBarColor: '#171819', statusBarContentColor: '#EEEAE5',
        navigationBarColor: '#201F20', navigationBarContentColor: '#EEEAE5' });
    } finally {
      await stage.loadContent('pages/Index');
    }
  }

  onWindowStageDestroy(): void {
    if (this.refreshWindowMetrics) {
      this.context.eventHub.off(REFRESH_DARKROOM_WINDOW_METRICS, this.refreshWindowMetrics);
      this.refreshWindowMetrics = undefined;
    }
  }
}
