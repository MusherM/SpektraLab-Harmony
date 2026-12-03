import { HvigorNode } from '@ohos/hvigor';
import { hapTasks } from '@ohos/hvigor-ohos-plugin';
import { readFileSync, statSync } from 'fs';
import { join } from 'path';

function verifyMaterials(entry: string): void {
  const raw = join(entry, 'src/main/resources/rawfile');
  function requireFile(path: string): void {
    const stat = statSync(path, { throwIfNoEntry: false });
    if (!stat || !stat.isFile() || !stat.size) {
      throw new Error('Missing or empty material resource: ' + path + '. Run scripts/stage-app.sh before packaging.');
    }
  }
  requireFile(join(entry, 'libs/arm64-v8a/libspektralab.so'));
  for (const name of ['engine-files.txt', 'engine-stamp.txt', 'stocks.json']) {
    requireFile(join(raw, name));
  }
  const files = readFileSync(join(raw, 'engine-files.txt'), 'utf8').trim().split('\n');
  const stamp = readFileSync(join(raw, 'engine-stamp.txt'), 'utf8').trim();
  if (!/^[a-f0-9]{64}$/.test(stamp) || files.some(name => !name.startsWith('engine/') || name.split('/').includes('..'))) {
    throw new Error('Invalid staged engine manifest');
  }
  for (const name of files) requireFile(join(raw, name));
  const stocks: { id: string, paper: boolean }[] = JSON.parse(readFileSync(join(raw, 'stocks.json'), 'utf8'));
  if (!stocks.some(s => s.paper === false) || !stocks.some(s => s.paper === true)) {
    throw new Error('Material catalog requires film and paper stocks');
  }
  for (const stock of stocks) {
    if (!files.includes('engine/profiles/' + stock.id + '.json')) throw new Error('Missing material profile: ' + stock.id);
  }
}

export default {
  system: hapTasks,
  plugins: [{
    pluginId: 'material-resources',
    apply(node: HvigorNode) {
      node.registerTask({
        name: 'verifyMaterialResources',
        run: () => verifyMaterials(node.getNodePath()),
        postDependencies: ['default@PreBuild']
      });
    }
  }]
};
