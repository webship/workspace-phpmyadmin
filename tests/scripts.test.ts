import test from 'node:test';
import assert from 'node:assert';
import fs from 'fs';
import os from 'os';
import path from 'path';
import { spawnSync } from 'child_process';

// Compiled, these tests run from dist/tests, so the package root is one folder further up.
const PKG = fs.existsSync(path.join(__dirname, '..', 'package.json')) ? path.join(__dirname, '..') : path.join(__dirname, '..', '..');
const FUNCTIONS = path.join(PKG, 'scripts', 'functions', 'fun-phpmyadmin.sh');

// The cucumber.js webship-js scaffolds, as far as the testing hook reads it.
const SCAFFOLD = `module.exports = {
  default: {
    requireModule: ['tsx/cjs'],
    require: [
      'node_modules/webship-js/tests/step-definitions/**/*.js',          // Webship-js core step definitions.
      'tests/step-definitions/**/*.js',                                  // Your custom step definitions.
    ],
    paths: ['tests/features/**/*.feature'],
    worldParameters: {
      launchUrl: process.env.LAUNCH_URL || 'http://localhost:8080',
    },
  },
};
`;

/**
 * A project folder with the testing stack scaffolded, and the tooling folder the installer would have filled. An app
 * of this plugin has the builder's .ddev/config.phpmyadmin.yaml; `installed` says whether it was built with --install.
 */
function project(kind: 'phpmyadmin' | 'drupal', installed = true) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'phpmyadmin-plugin-'));
  const dir = path.join(root, 'dev', 'site1');
  fs.mkdirSync(path.join(dir, '.ddev'), { recursive: true });
  fs.writeFileSync(path.join(dir, '.ddev', 'config.yaml'), `name: site1\ntype: ${kind === 'drupal' ? 'drupal11' : 'php'}\n`);
  if (kind === 'phpmyadmin') {
    fs.writeFileSync(path.join(dir, '.ddev', 'config.phpmyadmin.yaml'), `web_environment:\n  - PHPMYADMIN_VERSION=5.2.3\n  - PHPMYADMIN_TEST_DATA=${installed}\n`);
  }
  fs.writeFileSync(path.join(dir, 'cucumber.js'), SCAFFOLD);
  fs.writeFileSync(path.join(dir, 'package.json'), JSON.stringify({ name: 'site1', devDependencies: { 'webship-js': '^2.0.21' } }, null, 2));
  const scripts = path.join(root, 'core', 'scripts');
  const plugin = path.join(scripts, 'plugins', 'phpmyadmin');
  fs.mkdirSync(plugin, { recursive: true });
  fs.copyFileSync(path.join(PKG, 'testing/site.feature'), path.join(plugin, 'site.feature'));
  return { root, dir, scripts };
}

/**
 * Run bash with the plugin's functions sourced and `ddev` replaced by a recorder of its command lines; a run of the
 * accounts script also records the password file it is given, as the web container would read it.
 */
function bash(script: string, env: Record<string, string> = {}) {
  const fake = [
    'ddev() {',
    '  echo "ddev $*" >> "${DDEV_LOG:-/dev/null}" ;',
    '  case "$*" in',
    '    *".webship-accounts.sql"*) stat -c %a .webship-accounts.sql >> "${DDEV_STDIN:-/dev/null}" && cat .webship-accounts.sql >> "${DDEV_STDIN:-/dev/null}" ;;',
    '    *) if [ ! -t 0 ] ; then cat > /dev/null ; fi ;;',
    '  esac',
    '  return 0 ;',
    '}',
  ].join('\n');
  return spawnSync('bash', ['-c', `${fake}\nsource ${FUNCTIONS}\n${script}`], { encoding: 'utf8', env: { ...process.env, ...env } });
}

test('the default accounts: an administrator of every database, an editor and a viewer of the shop database', () => {
  const r = bash('set_phpmyadmin_users ; for u in "${users[@]}" ; do n="user_${u}_name" ; m="user_${u}_mail" ; p="user_${u}_password" ; g="user_${u}_role" ; echo "${!n}|${!m}|${!p}|${!g}" ; done');
  assert.strictEqual(r.status, 0, r.stderr);
  const rows = r.stdout.trim().split('\n').map((l) => l.split('|'));
  assert.deepStrictEqual(rows.map((x) => x[0]), ['administrator', 'editor', 'viewer']);
  assert.deepStrictEqual(rows.map((x) => x[3]), ['every privilege on every database, with GRANT OPTION', 'every privilege on webship_shop', 'SELECT and SHOW VIEW on webship_shop']);
  for (const [name, mail, password] of rows) {
    assert.strictEqual(mail, `${name}@example.com`);
    assert.ok(password.length >= 10 && /\d/.test(password) && /[A-Za-z]/.test(password) && /[^A-Za-z0-9]/.test(password), 'a password the default password rules accept');
  }
});

test('the accounts are made with SQL in the web container, the password in a file only its owner reads, never on a command line', () => {
  const p = project('phpmyadmin');
  const log = path.join(p.root, 'ddev.log');
  const stdin = path.join(p.root, 'stdin.log');
  const r = bash('set_phpmyadmin_users ; add_phpmyadmin_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log, DDEV_STDIN: stdin });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  const recorded = fs.readFileSync(log, 'utf8');
  assert.match(recorded, /ddev exec mysql -h db -uroot -proot < \.webship-accounts\.sql/);
  assert.doesNotMatch(recorded, /dD\.123123ddd/, 'no password on a command line');
  assert.doesNotMatch(r.stdout, /dD\.123123ddd/, 'no password in the output');
  const sql = fs.readFileSync(stdin, 'utf8').split('\n').filter(Boolean);
  assert.strictEqual(sql[0], '600', 'the file is the owner\'s only');
  assert.ok(sql.includes("CREATE USER 'viewer'@'%' IDENTIFIED BY 'dD.123123ddd';"), 'and holds the password');
  assert.ok(sql.includes("GRANT ALL PRIVILEGES ON *.* TO 'administrator'@'%' WITH GRANT OPTION;"));
  assert.ok(sql.includes("GRANT ALL PRIVILEGES ON `webship_shop`.* TO 'editor'@'%';"));
  assert.ok(sql.includes("GRANT SELECT, SHOW VIEW ON `webship_shop`.* TO 'viewer'@'%';"));
  assert.ok(!fs.existsSync(path.join(p.dir, '.webship-accounts.sql')), 'the file is deleted after');
});

test('cancelling the default accounts drops them from the server', () => {
  const p = project('phpmyadmin');
  const log = path.join(p.root, 'ddev.log');
  const r = bash('set_phpmyadmin_users ; cancel_phpmyadmin_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  assert.match(fs.readFileSync(log, 'utf8'), /DROP USER IF EXISTS 'administrator'@'%', 'editor'@'%', 'viewer'@'%'/);
});

test('a site built without --install has no test data: adding the accounts says so and changes nothing', () => {
  const p = project('phpmyadmin', false);
  const log = path.join(p.root, 'ddev.log');
  const r = bash('set_phpmyadmin_users ; add_phpmyadmin_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log });
  assert.notStrictEqual(r.status, 0);
  assert.match(r.stdout, /built without --install/);
  assert.ok(!fs.existsSync(log) || !/webship-accounts/.test(fs.readFileSync(log, 'utf8')));
});

test('a project that is not one of this plugin\'s is refused by its tools', () => {
  const p = project('drupal');
  const r = bash('set_phpmyadmin_users ; add_phpmyadmin_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.notStrictEqual(r.status, 0);
  assert.match(r.stdout, /no \.ddev\/config\.phpmyadmin\.yaml/);
});

test('the builder refuses a release that is not one, a server that is not one, a bad name, and --add-users without --install, before it changes anything', () => {
  const p = project('phpmyadmin');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', DDEV_LOG: path.join(p.root, 'ddev.log') };
  const fn = 'trim_project_name() { : ; } ; drop_database() { echo dropped ; } ; ddev_nodejs_version() { echo 24 ; } ; ddev_up() { : ; } ;';
  const tag = bash(`${fn} phpmyadmin_build`, { ...env, PROJECT_NAME: 'site2', PHPMYADMIN_VERSION: 'latest' });
  assert.notStrictEqual(tag.status, 0);
  assert.match(tag.stdout, /takes a release of the 5 line such as 5\.2\.3/);
  const server = bash(`${fn} phpmyadmin_build`, { ...env, PROJECT_NAME: 'site2', DB_SERVER: 'oracle' });
  assert.notStrictEqual(server.status, 0);
  assert.match(server.stdout, /--db-server takes a server and its version/);
  const users = bash(`${fn} phpmyadmin_build`, { ...env, PROJECT_NAME: 'site2', ADD_USERS: 'yes', INSTALL: '' });
  assert.notStrictEqual(users.status, 0);
  assert.match(users.stdout, /--add-users needs --install/);
  const name = bash(`${fn} phpmyadmin_build`, { ...env, PROJECT_NAME: 'My_Site' });
  assert.notStrictEqual(name.status, 0);
  assert.match(name.stdout, /must be small letters, digits and dashes/);
  for (const r of [tag, server, users, name]) assert.doesNotMatch(r.stdout, /dropped/, 'nothing was dropped');
});

test('the testing hook adds the pack, the tags, the browser messages and the users registry, once', () => {
  const p = project('phpmyadmin');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' };
  const first = bash(`testing_configure_phpmyadmin "${p.dir}"`, env);
  assert.strictEqual(first.status, 0, first.stderr + first.stdout);
  const pkg = JSON.parse(fs.readFileSync(path.join(p.dir, 'package.json'), 'utf8'));
  assert.strictEqual(pkg.devDependencies['@webship-js/phpmyadmin-steps'], '^2.0.0');
  const cucumber = fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8');
  assert.match(cucumber, /'node_modules\/webship-js\/tests\/step-definitions\/\*\*\/\*\.js',.*\n\s+'node_modules\/@webship-js\/phpmyadmin-steps\/tests\/step-definitions\/\*\*\/\*\.js',/, 'the pack after webship-js');
  assert.match(cucumber, /tags: process\.env\.CUCUMBER_TAGS \|\| 'not @wip and not @must-fail',/);
  assert.match(cucumber, /ignore: 'status of \(400\|403\|404\|500\)\|X-Frame-Options'/, 'the browser messages that are not the site\'s fault');
  assert.match(cucumber, /administrator: \{ username: process\.env\.CMS_ADMINISTRATOR_USERNAME \|\| 'administrator', password: process\.env\.CMS_ADMINISTRATOR_PASSWORD \|\| 'dD\.123123ddd' \},/);
  assert.match(cucumber, /viewer: \{ username: process\.env\.CMS_VIEWER_USERNAME \|\| 'viewer', password: process\.env\.CMS_VIEWER_PASSWORD \|\| 'dD\.123123ddd' \},/);
  assert.match(cucumber, /process\.env\.LAUNCH_URL \|\| 'https:\/\/site1\.ddev\.site'/, 'the address of the site');
  const feature = fs.readFileSync(path.join(p.dir, 'tests', 'features', 'site.feature'), 'utf8');
  assert.match(feature, /When I log in as "editor" with the login form/, 'a first feature');
  assert.match(first.stdout, /the default accounts are on the database server \(administrator editor viewer\)/);
  // A second run adds nothing and resets nothing.
  const again = bash(`testing_configure_phpmyadmin "${p.dir}"`, env);
  assert.strictEqual(again.status, 0, again.stderr);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), cucumber, 'the second run changes nothing in cucumber.js');
});

test('the testing hook leaves a project of another platform alone', () => {
  const p = project('drupal');
  const r = bash(`testing_configure_phpmyadmin "${p.dir}"`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.strictEqual(r.status, 0, r.stderr);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), SCAFFOLD);
  assert.strictEqual(r.stdout, '');
});
