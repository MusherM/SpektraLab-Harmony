import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { fileIo as fs } from '@kit.CoreFileKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { util } from '@kit.ArkTS';
import { BusinessError } from '@kit.BasicServicesKit';
import { AppLog } from './AppLog';

export interface PendingTarget {
  key: string;
  source: string;
  name: string;
  uri: string;
}

interface OpenTarget {
  pending: PendingTarget;
  file: fs.File;
}

// Only unfinished targets are kept. A later export can reopen the same empty album asset.
export class BatchAlbumTargets {
  private readonly store: preferences.Preferences;
  private pending: PendingTarget[];
  private readonly open = new Map<number, OpenTarget>();

  constructor(ctx: common.UIAbilityContext) {
    this.store = preferences.getPreferencesSync(ctx, { name: 'batch-album-targets' });
    this.pending = Object.keys(this.store.getAllSync())
      .filter((key: string) => key.startsWith('target-'))
      .map((key: string) => JSON.parse(this.store.getSync(key, '') as string) as PendingTarget);
  }

  private forget(target: PendingTarget): void {
    this.store.deleteSync(target.key);
    this.store.flushSync();
    this.pending = this.pending.filter((p: PendingTarget) => p.key !== target.key);
  }

  async reserve(index: number, source: string, title: string, extension: string,
    library: photoAccessHelper.PhotoAccessHelper): Promise<void> {
    const name = title + '.' + extension;
    let pending = this.pending.find((p: PendingTarget) => p.source === source && p.name === name &&
      !Array.from(this.open.values()).some((t: OpenTarget) => t.pending.uri === p.uri));
    let file: fs.File | undefined = undefined;
    if (pending) {
      try { file = await fs.open(pending.uri, fs.OpenMode.READ_WRITE); }
      catch (err) {
        if ((err as BusinessError).code !== 13900002) throw err as Error;
        this.forget(pending);
        pending = undefined;
      }
    }
    if (!pending) {
      const uri = await library.createAsset(photoAccessHelper.PhotoType.IMAGE, extension, { title: title });
      pending = { key: 'target-' + util.generateRandomUUID(), source: source, name: name, uri: uri };
      this.pending.push(pending);
      this.store.putSync(pending.key, JSON.stringify(pending));
      this.store.flushSync();
      file = await fs.open(uri, fs.OpenMode.READ_WRITE);
    }
    if (!file) throw new Error('未能打开相册目标');
    this.open.set(index, { pending: pending, file: file });
  }

  async write(index: number, temp: string): Promise<PendingTarget> {
    const target = this.open.get(index);
    if (!target) throw new Error('相册目标未就绪');
    const fd = target.file.fd;
    const size = fs.statSync(fd).size;
    const expected = fs.statSync(temp).size;
    // Following an interrupted write, reuse only a target with identical existing bytes.
    if (size > expected || (size > 0 && !this.matchesPrefix(fd, temp, size))) {
      this.forget(target.pending);
      throw new Error('相册目标已有其他内容，已保留，可重试本张');
    }
    if (size < expected) {
      try {
        if (size > 0) fs.lseek(fd, 0);
        await fs.copyFile(temp, fd);
        if (fs.statSync(fd).size !== expected) throw new Error('相册写入不完整');
        fs.fsyncSync(fd);
      } catch (err) {
        fs.truncateSync(fd, 0);
        throw err as Error;
      }
    }
    this.close(index);
    return target.pending;
  }

  finish(keys: string[]): void {
    for (const key of keys) this.store.deleteSync(key);
    this.store.flushSync();
  }

  private matchesPrefix(fd: number, temp: string, size: number): boolean {
    const input = fs.openSync(temp, fs.OpenMode.READ_ONLY);
    try {
      const a = new Uint8Array(65536);
      const b = new Uint8Array(65536);
      for (let offset = 0; offset < size; offset += a.length) {
        const length = Math.min(a.length, size - offset);
        if (fs.readSync(fd, a.buffer, { length: length }) !== length ||
          fs.readSync(input.fd, b.buffer, { length: length }) !== length) return false;
        for (let i = 0; i < length; i++) if (a[i] !== b[i]) return false;
      }
      return true;
    } finally { fs.closeSync(input); }
  }

  close(index: number): void {
    const target = this.open.get(index);
    if (!target) return;
    this.open.delete(index);
    fs.closeSync(target.file);
  }

  closeAll(): void {
    this.open.forEach((_target: OpenTarget, index: number) => {
      try { this.close(index); } catch (err) { AppLog.failure('batch album close', err as BusinessError); }
    });
  }
}
