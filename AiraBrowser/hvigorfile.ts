import { appTasks } from '@ohos/hvigor-ohos-plugin';
import { HvigorNode, HvigorPlugin } from '@ohos/hvigor';
import { execFileSync } from 'node:child_process';
import { resolve } from 'node:path';

const sharedComponentGuard: HvigorPlugin = {
  pluginId: 'browser-shared-components',
  apply(node: HvigorNode): void {
    execFileSync(process.execPath, [resolve(node.getNodePath(), '../scripts/check-api-baseline.cjs'),
      resolve(node.getNodePath(), 'build-profile.json5')], { stdio: 'inherit' });
    execFileSync(process.execPath, [resolve(node.getNodePath(), '../scripts/check-shared-components.cjs')],
      { stdio: 'inherit' });
    execFileSync(process.execPath, [resolve(node.getNodePath(), '../scripts/generate-media-video-frame-probe.cjs')],
      { stdio: 'inherit' });
  }
};

export default { system: appTasks, plugins: [sharedComponentGuard] };
