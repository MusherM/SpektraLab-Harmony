import { common, bundleManager } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { updateManager } from '@kit.AppGalleryKit';
import { automaticUpdateAllowed, UPDATE_SNOOZE_MS } from './UpdateRules';
import {
  nextSeenVersionCode,
  normalizeSeenVersionCode,
  shouldAutoShowReleaseNotes
} from './ReleaseNotesRules';
import { AppLog } from './AppLog';

const DEFERRED_UNTIL: string = 'updateDeferredUntil';
const RELEASE_NOTES_SEEN_VERSION_CODE: string = 'releaseNotesSeenVersionCode';

export class AppUpdateService {
  static automaticAttempted: boolean = false;
  static releaseNotesAttempted: boolean = false;

  static automaticAllowed(context: common.UIAbilityContext): boolean {
    const settings = preferences.getPreferencesSync(context, {name: 'settings'});
    const until = settings.getSync(DEFERRED_UNTIL, 0) as number;
    const allowed = automaticUpdateAllowed(until, Date.now());
    if (!allowed) AppLog.record('update automatic snoozed until=' + until);
    return allowed;
  }

  static defer(context: common.UIAbilityContext): void {
    const settings = preferences.getPreferencesSync(context, {name: 'settings'});
    const until = Date.now() + UPDATE_SNOOZE_MS;
    settings.putSync(DEFERRED_UNTIL, until);
    settings.flushSync();
    AppLog.record('update snoozed until=' + until);
  }

  static seenReleaseNotesVersionCode(context: common.UIAbilityContext): number {
    const settings = preferences.getPreferencesSync(context, {name: 'settings'});
    const raw = settings.getSync(RELEASE_NOTES_SEEN_VERSION_CODE, 0) as number;
    return normalizeSeenVersionCode(raw);
  }

  static shouldAutoShowReleaseNotes(context: common.UIAbilityContext, hasContent: boolean): boolean {
    if (AppStorage.get<boolean>('releaseNotesPreviewReset') === true) {
      AppStorage.setOrCreate('releaseNotesPreviewReset', false);
      try {
        const settings = preferences.getPreferencesSync(context, {name: 'settings'});
        settings.putSync(RELEASE_NOTES_SEEN_VERSION_CODE, 0);
        settings.flushSync();
        AppLog.record('release notes debug reset seenVersionCode=0');
      } catch (_) {}
    }
    const current = AppUpdateService.versionCode();
    const seen = AppUpdateService.seenReleaseNotesVersionCode(context);
    const show = shouldAutoShowReleaseNotes(current, seen, hasContent);
    AppLog.record('release notes auto check current=' + current + ' seen=' + seen + ' show=' + show);
    return show;
  }

  static markReleaseNotesSeen(context: common.UIAbilityContext, versionCode?: number): boolean {
    try {
      const settings = preferences.getPreferencesSync(context, {name: 'settings'});
      const seen = normalizeSeenVersionCode(settings.getSync(RELEASE_NOTES_SEEN_VERSION_CODE, 0) as number);
      const target = versionCode !== undefined ? versionCode : AppUpdateService.versionCode();
      const next = nextSeenVersionCode(target, seen);
      if (next <= 0) return false;
      if (next !== seen) {
        settings.putSync(RELEASE_NOTES_SEEN_VERSION_CODE, next);
      }
      // A previous flush can fail after updating the in-memory value.
      settings.flushSync();
      AppLog.record('release notes marked seen versionCode=' + next);
      return true;
    } catch (err) {
      AppLog.record('release notes mark seen failed: ' + String(err));
      return false;
    }
  }

  static async hasUpdate(context: common.UIAbilityContext): Promise<boolean> {
    if (AppStorage.get<boolean>('updatePreviewAvailable') === true) {
      AppLog.record('update check debug result=available');
      return true;
    }
    const result = await updateManager.checkAppUpdate(context);
    AppLog.record('update check result=' + result.updateAvailable);
    return result.updateAvailable === updateManager.UpdateAvailableCode.LATER_VERSION_EXIST;
  }

  static bundleName(): string {
    return bundleManager.getBundleInfoForSelfSync(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT).name;
  }

  static versionName(): string {
    return bundleManager.getBundleInfoForSelfSync(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT).versionName;
  }

  static versionCode(): number {
    return bundleManager.getBundleInfoForSelfSync(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT).versionCode;
  }
}
