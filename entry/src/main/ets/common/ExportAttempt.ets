export function isGalleryPermissionError(code?: number | string, message?: string): boolean {
  if (code !== undefined) {
    const normalized = typeof code === 'number' ? code : Number(String(code).trim());
    if (normalized === 201 || normalized === 13900012) return true;
  }
  const text = (message ?? '').toLowerCase();
  return text.includes('permission denied') ||
    text.includes('permission verification failed') ||
    text.includes('no permission');
}

export class ExportAttempt {
  nativeOperation: number = 0;
  cancelled: boolean = false;
  committing: boolean = false;
  private confirmation?: Promise<void>;
  private resume?: () => void;

  requestConfirmation(): boolean {
    if (this.cancelled || this.committing || this.confirmation) return false;
    this.confirmation = new Promise<void>((resolve) => { this.resume = resolve; });
    return true;
  }

  resolveConfirmation(cancel: boolean): void {
    if (cancel) this.cancelled = true;
    const resume = this.resume;
    this.confirmation = undefined;
    this.resume = undefined;
    resume?.();
  }

  async beginCommit(): Promise<boolean> {
    while (this.confirmation) await this.confirmation;
    if (this.cancelled) return false;
    this.committing = true;
    return true;
  }
}
