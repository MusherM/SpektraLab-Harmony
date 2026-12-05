import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {stripTypeScriptTypes} from 'node:module';

const page = readFileSync(new URL('../entry/src/main/ets/pages/Index.ets', import.meta.url), 'utf8');
function method(name) {
  const start = page.search(new RegExp('^  private (async )?' + name + '\\(', 'm'));
  assert.ok(start >= 0, name);
  return page.slice(start, page.indexOf('\n  }', start) + 4);
}

const methods = ['runBatchExport', 'reserveBatchTarget', 'cancelBatchExport', 'resumeSaveAuthorization', 'resumeBatchGrant'];
const classCode = stripTypeScriptTypes('class Page {\n' + methods.map(method).join('\n') + '\n}');
const size = {width: 2, height: 3};
async function scenario(mode) {
  let grantValid = true;
  let deny = mode !== 'slow';
  const open = new Set(), writes = [], failures = [];
  let finalized = false;
  class Targets {
    async reserve(i, source, title, extension, library, recipe) {
      assert.equal(JSON.parse(recipe)[1], 'HIGH');
      if (!grantValid || (i === 3 && deny)) throw Object.assign(new Error('permission'), {code:201});
      open.add(i);
    }
    has(i) { return open.has(i); }
    async write(i) {
      assert.ok(open.delete(i), 'destination already open');
      writes.push(i);
      return {key:String(i), name:String(i)};
    }
    retainedStages() { return []; }
    closeAll() { open.clear(); }
    finish(keys) { assert.equal(keys.length, 20); finalized = true; }
  }
  const noop = () => {};
  const deps = {
    BatchAlbumTargets:Targets, exportTitle:()=>'test', isGalleryPermissionError:code=>code===201,
    photoAccessHelper:{getPhotoAccessHelper:()=>({})}, AppLog:{record:noop,failure:(where,e)=>failures.push([where,e.message])},
    exportMime:()=> 'image/jpeg', exportExtension:()=> 'jpg', normalizeExportQuality:q=>q, isFastExport:()=>false,
    ExportAttempt:class {beginCommit(){return true;}}, nativeEngine:{beginOperation:noop,endOperation:noop},
    canExportBatchItem:()=>true, NO_FRAME:{id:''}, util:{generateRandomUUID:()=> 'temp'},
    fs:{OpenMode:{},openSync:()=>({fd:1}),statSync:()=>({size:20}),closeSync:noop,unlinkSync:noop},
    image:{createImagePacker:()=>({release:noop,packToFile:noop}),
      createImageSource:()=>({getImageInfo:()=>({mimeType:'image/jpeg',size}),release:noop})},
    AppReviewService:{recordExport:noop}
  };
  const Page = new Function(...Object.keys(deps), classCode + '\nreturn Page;')(...Object.values(deps));
  const items = Array.from({length:20}, (_,id)=>({id, name:String(id), geometry:{angle:0}, borderFramings:new Map()}));
  const ui = Object.assign(new Page(), {
    exportQuality:"HIGH", exportSummary:{exportableIndices:items.map(x=>x.id)}, completedAlbumKeys:new Map(), predecodeTimer:-1,
    editorActive:true, batchItems:items, borders:[], cancelBatchPreload:noop, evictAllInactivePhotoCache:noop,
    getUIContext:()=>({getHostContext:()=>({})}), bumpBatch:noop, framingKey:noop,
    async renderOriginalForItem(item) {
      if (item.id === 9) {
        grantValid = false;
        this.exportQuality = 'FAST';
      }
      return {getImageInfoSync:()=>({size}),release:noop};
    }
  });
  const run = ui.runBatchExport();
  await new Promise(resolve=>setImmediate(resolve));
  assert.equal(ui.exportModalState, 'ready');
  assert.equal(open.size, 0, 'album destinations created before user grant');
  assert.deepEqual(writes, []);
  grantValid = true;
  ui.resumeBatchGrant();
  await new Promise(resolve=>setImmediate(resolve));
  if (mode !== 'slow') {
    assert.equal(ui.exportModalState, 'waitingGrant');
    assert.deepEqual(writes, [0,1,2]);
    deny = false;
    if (mode === 'cancel') ui.cancelBatchExport();
    else ui.resumeBatchGrant();
  }
  await run;
  assert.deepEqual(failures, []);
  assert.equal(ui.exportModalState, 'done');
  assert.equal(ui.busy,false);
  assert.deepEqual(writes,mode === 'cancel' ? [0,1,2] : items.map(x=>x.id));
  assert.equal(ui.exportSavedCount,writes.length);
  assert.equal(open.size,0);
  assert.equal(finalized,mode !== 'cancel');
}
for (const mode of ['slow','renew','cancel']) await scenario(mode);
console.log('PASS page export across grant expiry, denied then renewed, cancelled while waiting');
