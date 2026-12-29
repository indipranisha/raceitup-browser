// node tests/web_upgrade.cjs <previous run directory> [candidate run directory]
// All profile bytes come from the exported game running inside this test.
const {spawnSync} = require('node:child_process');
const path = require('node:path');
const [oldBuild, newBuild = 'dist/run'] = process.argv.slice(2);
if (!oldBuild) throw new Error('Supply the previous export directory');
let profile = '';
for (const phase of ['seed', 'race', 'reload']) {
  const build = phase === 'seed' ? oldBuild : newBuild;
  const test = path.join(__dirname, 'web_menus.cjs');
  const result = spawnSync(process.execPath, [test, build, 'web_upgrade', phase], {
    input: profile, encoding: 'utf8', timeout: 45000
  });
  if (result.error) throw result.error;
  profile = '';
  for (const line of result.stdout.split(/\r?\n/)) {
    if (line.startsWith('PROFILE ')) profile = line.slice(8);
    else if (line) console.log(line);
  }
  if (result.stderr) process.stderr.write(result.stderr);
  if (result.status !== 0 || (!profile && phase !== 'reload')) {
    throw new Error('Upgrade test failed in ' + phase);
  }
}
