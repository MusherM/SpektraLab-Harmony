// Load the production common modules. Tests supply only the platform APIs they exercise.
import { readFileSync } from 'node:fs';
import { registerHooks, stripTypeScriptTypes } from 'node:module';

export function loadCommonModules(platform = {}) {
  globalThis.testPlatform = platform;
  const base = new URL('../../entry/src/main/ets/common/', import.meta.url);
  registerHooks({
    resolve(name, context, next) {
      if (Object.hasOwn(platform, name)) return { shortCircuit: true, url: 'platform:' + name };
      if (context.parentURL?.endsWith('.ets') && name.startsWith('./')) {
        return { shortCircuit: true, url: new URL(name + '.ets', context.parentURL).href };
      }
      return next(name, context);
    },
    load(url, context, next) {
      if (url.startsWith('platform:')) {
        const name = url.slice(9);
        const source = Object.keys(platform[name]).map(key =>
          'export const ' + key + ' = globalThis.testPlatform[' + JSON.stringify(name) + '].' + key + ';').join('\n');
        return { shortCircuit: true, format: 'module', source };
      }
      if (url.endsWith('.ets')) {
        return { shortCircuit: true, format: 'module', source: stripTypeScriptTypes(readFileSync(new URL(url), 'utf8')) };
      }
      return next(url, context);
    }
  });
  return name => import(new URL(name + '.ets', base));
}
