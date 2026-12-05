import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { stripTypeScriptTypes } from 'node:module';
import { loadCommonModules } from './helpers/host-ets.mjs';

const common = loadCommonModules({
  '@kit.BasicServicesKit': { BusinessError: Error }, '@kit.ImageKit': { image: {} }, '@kit.CoreFileKit': { fileIo: {} }
});
const batch = await common('BatchRules');
const { exportTitle, materialPairFromFilename } = await common('MaterialNames');
const { fullPhoto, cropRegion, selectRatio, turnPhoto } = await common('PhotoGeometry');
const raw = new URL('../entry/src/main/resources/rawfile/', import.meta.url);
const stocks = JSON.parse(readFileSync(new URL('stocks.json', raw)));
const films = stocks.filter(s => !s.paper);
const papers = stocks.filter(s => s.paper);
const defaultPaper = 'kodak_portra_endura';
const defaultFilm = 'kodak_portra_400';
const fresh = name => batch.createBatchPhoto(name, 'file://' + name, name, defaultPaper);
const pick = (photo, stock) => batch.applyStockPickToItem(photo, stock, films, papers, defaultFilm, defaultPaper);

for (const stock of stocks) {
  const cover = readFileSync(new URL('materials/' + stock.id + '.webp', raw));
  assert.equal(cover.toString('ascii', 8, 12), 'WEBP', stock.id);
}
// Evaluate the recipe declarations preceding the ArkUI component.
const gallery = readFileSync(new URL('../entry/src/main/ets/pages/HomeGallery.ets', import.meta.url), 'utf8');
const declarations = gallery.slice(gallery.indexOf('export interface HomeRecipe'), gallery.indexOf('@Component'));
const { HOME_RECIPES } = await import('data:text/javascript;base64,' +
  Buffer.from(stripTypeScriptTypes(declarations)).toString('base64'));
assert.ok(HOME_RECIPES.length >= 5);
for (const recipe of HOME_RECIPES) {
  const film = films.find(f => f.id === recipe.film);
  const paper = papers.find(p => p.id === recipe.paper);
  assert.ok(film && paper, recipe.id);
  assert.equal(film.monochrome, paper.monochrome);
  const image = readFileSync(new URL(recipe.image, raw));
  assert.equal(image.readUInt16BE(), 0xffd8, recipe.id);
  for (const name of ['拍摄.JPG', '胶卷.NEF']) {
    const item = batch.createBatchPhoto('1', 'file://' + name, name, defaultPaper, film.id, paper.id, film.monochrome);
    assert.equal(item.linear, name.endsWith('.NEF'));
    assert.equal(item.lastColorPaper, film.monochrome ? defaultPaper : paper.id);
    assert.deepEqual([item.film, item.paper], [film.id, paper.id]);
    assert.equal(batch.canExportBatchItem(item), true);
  }
}
let pairs = 0;
for (const film of films) {
  for (const paper of papers) {
    const photo = fresh('旅行_01.NEF');
    assert.equal(batch.canExportBatchItem(photo), false);
    pick(photo, film);
    assert.equal(photo.film, film.id);
    const previous = photo.paper;
    const changed = pick(photo, paper);
    const allowed = !film.reversal && film.monochrome === paper.monochrome;
    assert.equal(changed, allowed && previous !== paper.id);
    assert.equal(photo.paper, allowed ? paper.id : previous);
    assert.equal(batch.canExportBatchItem(photo), true);
    const title = exportTitle(photo.name, photo.film, photo.paper);
    assert.deepEqual(materialPairFromFilename(title + '.jpg'), { film: film.id, paper: photo.paper });
    batch.resetBatchPhoto(photo, defaultPaper);
    assert.equal(batch.canExportBatchItem(photo), false);
    pairs++;
  }
}

const source = fresh('a.jpg');
const target = fresh('b.dng');
pick(source, films.find(f => f.id === defaultFilm));
batch.applyAdjustmentToItem(source, 0, 2);
batch.applyAdjustmentToItem(source, 1, 1.5);
batch.applyToneToItem(source, 2, -38);
source.geometry = selectRatio(fullPhoto(), '3:2', 1);
const options = { ...batch.defaultSyncOptions(), cropRatio: true };
batch.applySyncFromSource(source, target, options, selectRatio);
assert.equal(target.pendingCropRatio, '3:2');
assert.deepEqual(target.values, [0, 1.5, 1, 1]);
assert.deepEqual(target.tone, [0, 0, -38]);
target.widthPx = 600;
target.heightPx = 400;
target.rawRotation = 90;
batch.applySyncFromSource(source, target, options, selectRatio);
assert.equal(target.pendingCropRatio, '');
assert.deepEqual(cropRegion(target.geometry, 400, 600).size, { width: 399, height: 266 });
assert.equal(batch.applySyncFromSource(source, target, options, selectRatio), false);
batch.applyToneToItem(target, 2, 30);
assert.equal(source.tone[2], -38);

for (const [w, h] of [[1, 1], [1, 613], [1023, 769], [4096, 3072]]) {
  for (const ratio of ['free', 'original', '1:1', '4:3', '3:2', '16:9', '3:4', '2:3', '9:16']) {
    const crop = selectRatio(fullPhoto(), ratio, w/h);
    const box = cropRegion(crop, w, h);
    assert.ok(box.size.width > 0 && box.size.height > 0 && box.x >= 0 && box.y >= 0);
    assert.ok(box.x + box.size.width <= w && box.y + box.size.height <= h);
    const restored = turnPhoto(turnPhoto(crop, true), false);
    assert.deepEqual(cropRegion(restored, w, h), box);
  }
}
console.log('PASS actual catalog film/paper transitions:', pairs, 'and 36 crop/rotation cases, deferred sync');
