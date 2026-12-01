export interface ReleaseNotesLayout {
  dialogWidthVp: number;
  maxDialogHeightVp: number;
  scrollMaxHeightVp: number;
  compact: boolean;
}

export type StartupUpdateAction = 'none' | 'releaseNotes' | 'checkUpdate';

const MIN_DIALOG_WIDTH_VP: number = 280;
const MAX_DIALOG_WIDTH_VP: number = 460;
const HORIZONTAL_MARGIN_VP: number = 36;
const VERTICAL_MARGIN_VP: number = 32;
const MAX_DIALOG_HEIGHT_VP: number = 760;
const MIN_SCROLL_HEIGHT_VP: number = 140;

export function normalizeSeenVersionCode(seenVersionCode: number): number {
  if (!Number.isFinite(seenVersionCode) || seenVersionCode <= 0) return 0;
  return Math.floor(seenVersionCode);
}

export function normalizeCurrentVersionCode(currentVersionCode: number): number {
  if (!Number.isFinite(currentVersionCode) || currentVersionCode <= 0) return 0;
  return Math.floor(currentVersionCode);
}

export function shouldAutoShowReleaseNotes(
  currentVersionCode: number,
  seenVersionCode: number,
  hasContent: boolean
): boolean {
  if (!hasContent) return false;
  const current = normalizeCurrentVersionCode(currentVersionCode);
  if (current <= 0) return false;
  const seen = normalizeSeenVersionCode(seenVersionCode);
  return current > seen;
}

export function nextSeenVersionCode(currentVersionCode: number, seenVersionCode: number): number {
  const current = normalizeCurrentVersionCode(currentVersionCode);
  const seen = normalizeSeenVersionCode(seenVersionCode);
  return Math.max(current, seen);
}

export function resolveStartupUpdateAction(
  shouldShowReleaseNotes: boolean,
  releaseNotesAttempted: boolean,
  updateCheckAttempted: boolean,
  updatePromptOpen: boolean,
  releaseNotesOpen: boolean
): StartupUpdateAction {
  if (releaseNotesOpen || updatePromptOpen) return 'none';
  if (shouldShowReleaseNotes && !releaseNotesAttempted) return 'releaseNotes';
  if (!updateCheckAttempted) return 'checkUpdate';
  return 'none';
}

export function canOpenUpdatePrompt(
  manual: boolean,
  releaseNotesOpen: boolean,
  updatePromptOpen: boolean
): boolean {
  if (updatePromptOpen) return false;
  if (!manual && releaseNotesOpen) return false;
  return true;
}

export function resolveDefaultReleaseNoteVersionId(versionIds: string[]): string {
  for (let i = 0; i < versionIds.length; i++) {
    const id = versionIds[i];
    if (typeof id === 'string' && id.length > 0) {
      return id;
    }
  }
  return '';
}

export function resolveSelectedReleaseNoteVersionId(requestedId: string, versionIds: string[]): string {
  if (typeof requestedId === 'string' && requestedId.length > 0 && versionIds.includes(requestedId)) {
    return requestedId;
  }
  return resolveDefaultReleaseNoteVersionId(versionIds);
}

export function filterReleaseNoteSectionIds(sectionIdsByVersion: string[], allSectionIds: string[]): string[] {
  const validSet = new Set<string>(allSectionIds);
  const seen = new Set<string>();
  const matched: string[] = [];
  for (let i = 0; i < sectionIdsByVersion.length; i++) {
    const id = sectionIdsByVersion[i];
    if (validSet.has(id) && !seen.has(id)) {
      seen.add(id);
      matched.push(id);
    }
  }
  return matched.length > 0 ? matched : allSectionIds.slice();
}

export function computeReleaseNotesLayout(
  windowWidthVp: number,
  windowHeightVp: number,
  topInsetVp: number,
  bottomInsetVp: number,
  leftInsetVp: number = 0,
  rightInsetVp: number = 0
): ReleaseNotesLayout {
  const safeWidth = Number.isFinite(windowWidthVp) && windowWidthVp > 0 ? windowWidthVp : 390;
  const safeHeight = Number.isFinite(windowHeightVp) && windowHeightVp > 0 ? windowHeightVp : 844;
  const safeTop = Number.isFinite(topInsetVp) && topInsetVp > 0 ? topInsetVp : 0;
  const safeBottom = Number.isFinite(bottomInsetVp) && bottomInsetVp > 0 ? bottomInsetVp : 0;
  const safeLeft = Number.isFinite(leftInsetVp) && leftInsetVp > 0 ? leftInsetVp : 0;
  const safeRight = Number.isFinite(rightInsetVp) && rightInsetVp > 0 ? rightInsetVp : 0;

  const availableWidth = Math.max(MIN_DIALOG_WIDTH_VP, safeWidth - safeLeft - safeRight - HORIZONTAL_MARGIN_VP);
  const dialogWidthVp = Math.round(Math.min(MAX_DIALOG_WIDTH_VP, Math.max(MIN_DIALOG_WIDTH_VP, availableWidth)));

  const availableHeight = Math.max(280, safeHeight - safeTop - safeBottom - VERTICAL_MARGIN_VP);
  const compact = availableHeight < 560;
  const maxDialogHeightVp = Math.round(Math.min(MAX_DIALOG_HEIGHT_VP, availableHeight * (compact ? 0.92 : 0.86)));
  const chromeHeight = compact ? 196 : 242;
  const scrollMaxHeightVp = Math.round(Math.max(MIN_SCROLL_HEIGHT_VP, maxDialogHeightVp - chromeHeight));

  return {
    dialogWidthVp,
    maxDialogHeightVp,
    scrollMaxHeightVp,
    compact
  };
}
