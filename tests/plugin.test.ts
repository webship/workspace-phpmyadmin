import test from 'node:test';
import assert from 'node:assert';
import fs from 'fs';
import path from 'path';
import { spawnSync } from 'child_process';

import { register, assistantContext, PLATFORM, COMMANDS, AGENTS } from '../src/index';

// Compiled, these tests run from dist/tests, so the package root is one folder further up.
const PKG = fs.existsSync(path.join(__dirname, '..', 'package.json')) ? path.join(__dirname, '..') : path.join(__dirname, '..', '..');
const read = (f: string) => fs.readFileSync(path.join(PKG, f), 'utf8');
const manifest = JSON.parse(read('package.json')).workspacePlugin;

test('the manifest names the platform, and every file it names ships', () => {
  assert.strictEqual(manifest.name, PLATFORM);
  const named = [...manifest.commands.files, ...manifest.scripts.functions, ...manifest.scripts.args, ...manifest.scripts.machine,
    ...manifest.ai.agents, ...manifest.ai.skills, ...manifest.ai.commands, ...manifest.ai.prompts, ...manifest.features];
  for (const f of named) assert.ok(fs.existsSync(path.join(PKG, f)), `${f} is in the package`);
  assert.deepStrictEqual(manifest.commands.files.map((f: string) => path.basename(f)), COMMANDS);
  assert.deepStrictEqual(manifest.ai.agents.map((f: string) => path.basename(f, '.md')), AGENTS);
  assert.deepStrictEqual(manifest.commands.types, ['sites'], 'the commands go to sites folders only');
  const files: string[] = JSON.parse(read('package.json')).files;
  for (const f of named) assert.ok(files.includes(f.split('/')[0]), `${f} is published with the package`);
  // The machine files land side by side in core/scripts/plugins/phpmyadmin/: no two may share a name.
  const names = manifest.scripts.machine.map((f: string) => path.basename(f));
  assert.strictEqual(new Set(names).size, names.length, 'the machine files have names of their own');
  assert.deepStrictEqual(names, ['site.feature', 'test-data.sql'], 'the first feature of a site and the test data go beside the functions');
});

test('every command finds the workspace by itself, names its folder, and sources its args from where the installer puts them', () => {
  for (const f of manifest.commands.files) {
    const src = read(f);
    assert.match(src, /^#!\/usr\/bin\/env bash/, `${f} is a bash script`);
    assert.match(src, /WORKSPACE_SCRIPTS="\$\{WORKSPACE_SCRIPTS:-\$\(cd "\$\(dirname "\$\{BASH_SOURCE\[0\]\}"\)\/\.\.\/core\/scripts" && pwd\)\}"/, `${f} locates the tooling from its own path`);
    assert.match(src, /workspace\.__WORKSPACE__\.settings\.yml/, `${f} loads the settings of the folder it is installed into`);
    assert.match(src, /source \$\{WORKSPACE_SCRIPTS\}\/plugins\/phpmyadmin\/args\/arg-[a-z-]+\.sh \|\| exit 1 ;/, `${f} reads its arguments from the plugin's args`);
    assert.match(src, /^distribution_name="phpmyadmin";$/m, `${f}: the user list of the core's tools is phpmyadmin`);
    const last = src.trim().split('\n').pop() as string;
    assert.match(read('scripts/functions/fun-phpmyadmin.sh'), new RegExp(`^function ${last.replace(/ ;$/, '')}\\(\\)`, 'm'), `${f} ends by calling a function the plugin defines`);
  }
  assert.match(read('commands/cmd-phpmyadmin-project.sh'), /^# workspace-name: phpMyAdmin \(the web database manager, with the test databases\)$/m, 'the builder carries the name the Build list shows');
  assert.doesNotMatch(read('commands/cmd-tools-phpmyadmin-cli.sh'), /^# workspace-name:/m, 'a tool is not a builder');
});

test('every shell script parses', () => {
  for (const f of [...manifest.commands.files, ...manifest.scripts.functions, ...manifest.scripts.args]) {
    const r = spawnSync('bash', ['-n', path.join(PKG, f)], { encoding: 'utf8' });
    assert.strictEqual(r.status, 0, `${f}: ${r.stderr}`);
  }
});

test('the claim file is the plugin\'s own name, and is a real overlay of the container tool: the release and the test data', () => {
  const src = read('scripts/functions/fun-phpmyadmin.sh');
  assert.match(src, /\.ddev\/config\.phpmyadmin\.yaml/, 'the file the core reads as the plugin\'s claim (#490): config.<plugin>.yaml');
  assert.match(src, /^web_environment:\n  - PHPMYADMIN_VERSION=\$\{version\}\n  - PHPMYADMIN_TEST_DATA=\$\{install\}$/m, 'the web container is told the release and whether the test data is in');
  assert.match(src, /mem_limit: 1g/, 'every container has a memory cap');
  assert.match(src, /^function set_phpmyadmin_users\(\) \{/m, 'the claim names a plugin with a user list: set_<plugin>_users');
});

test('the functions carry the names the core\'s tools look for, and build the site the official way', () => {
  const src = read('scripts/functions/fun-phpmyadmin.sh');
  for (const fn of ['set_phpmyadmin_users', 'add_phpmyadmin_users', 'cancel_phpmyadmin_users', 'testing_configure_phpmyadmin', 'phpmyadmin_build', 'phpmyadmin_cli_tool']) {
    assert.match(src, new RegExp(`^function ${fn}\\(\\) \\{`, 'm'), `${fn} is defined`);
  }
  assert.match(src, /--project-type=php --docroot=\$\{PHPMYADMIN_DOCROOT\}/, 'a php project (DDEV has no type for the manager)');
  assert.match(src, /readonly PHPMYADMIN_DOCROOT='public';/, 'the public docroot');
  assert.match(src, /--nodejs-version=\$\(ddev_nodejs_version\)/, 'the project carries the Node.js of the workspace rule');
  assert.match(src, /readonly PHPMYADMIN_DEFAULT_VERSION='5\.2\.3';/, 'the current release');
  assert.match(src, /https:\/\/files\.phpmyadmin\.net\/phpMyAdmin\/\$\{version\}\/phpMyAdmin-\$\{version\}-all-languages\.tar\.gz/, 'the official release archive');
  assert.match(src, /sha256sum app\.tgz/, 'checked against its published SHA-256');
  assert.match(src, /auth_type'\] = 'cookie'/, 'the cookie login');
  assert.match(src, /AllowNoPassword'\] = false/, 'no password-less login');
  assert.match(src, /VersionCheck'\] = false/, 'no version check');
  assert.match(src, /SendErrorReports'\] = 'never'/, 'no error reports sent out');
  assert.match(src, /RememberSorting'\] = false/, 'no sort kept between visits');
  assert.match(src, /sql\/create_tables\.sql/, 'the configuration storage from the release\'s own SQL');
  assert.match(src, /openssl rand -hex 32/, 'a random secret');
  assert.match(src, /plugins\/phpmyadmin\/test-data\.sql/, 'the test data placed beside the functions');
  assert.match(src, /umask 077 ; \{/, 'the accounts\' password goes to a file only its owner reads, never on a command line');
  assert.match(src, /--query|QUERY/, 'the tool runs SQL');
  assert.match(src, /mysql -h db -uroot -proot --table < \.webship-query\.sql/, 'a query goes in a file, run in the web container');
  assert.doesNotMatch(src, /ddev stop -y/, 'ddev stop takes no -y');
});

test('the help of --query shows a statement, and --db-server a server', () => {
  assert.match(read('scripts/args/arg-phpmyadmin-cli.sh'), /Example: --query "SELECT COUNT\(\*\) FROM webship_shop\.products"/);
  assert.match(read('scripts/args/arg-phpmyadmin.sh'), /Example: --db-server mysql:8\.0/);
  assert.ok(read('README.md').includes('--query "SELECT COUNT(*) FROM webship_shop.products"'), 'the README shows it');
  assert.ok(read('ai/agents/phpmyadmin-site-builder.md').includes('--db-server mysql:8.0'), 'the site-builder agent shows it');
});

test('each agent is a definition the AI Agents folder can list: named after its file, described, on the fable model', () => {
  for (const f of manifest.ai.agents) {
    const src = read(f);
    const head = src.split('\n---\n')[0];
    assert.match(head, /^---\n/, `${f} opens with frontmatter`);
    assert.match(head, new RegExp(`^name: ${path.basename(f, '.md')}$`, 'm'));
    assert.match(head, /^description: .{80,}$/m, `${f} says when to use it`);
    assert.match(head, /^model: fable$/m);
    assert.match(head, /^tools:\n(  - \S+\n?)+/m);
    assert.match(src, /cmd-tools-testing\.sh|cmd-phpmyadmin-project\.sh/, `${f} names the plugin's commands`);
  }
  const tester = read('ai/agents/phpmyadmin-tester.md');
  assert.match(tester, /Never create or delete an account, and never change a password, in a suite/);
  assert.match(tester, /No platform name in a step phrase/);
  assert.match(tester, /Playwright MCP browser first/);
});

test('register() adds the assistant context and nothing else', () => {
  const calls: string[] = [];
  const api: any = { name: 'phpmyadmin', addAssistantContext: (fn: () => string) => calls.push(fn()) };
  register(api);
  assert.strictEqual(calls.length, 1);
  assert.strictEqual(calls[0], assistantContext());
  for (const c of COMMANDS) assert.ok(calls[0].includes(c), `the assistant is told about ${c}`);
  for (const a of AGENTS) assert.ok(calls[0].includes(a), `the assistant is told about ${a}`);
});

test('the docs say container-based, name only what ships, and carry no personal value', () => {
  const docs = ['README.md', ...manifest.ai.agents, 'scripts/functions/fun-phpmyadmin.sh'];
  for (const f of docs) {
    const src = read(f);
    assert.doesNotMatch(src, /DDEV-only/i, `${f}: the workspace is container-based, DDEV by default`);
    assert.doesNotMatch(src, /\/home\/(?!YOUR_USER)[a-z]/, `${f} carries no personal path`);
    const mails = src.match(/[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+\.[a-z]{2,}/g) || [];
    for (const m of mails) assert.match(m, /@example\.(com|org)$/, `${f}: ${m} is not an example address`);
  }
  for (const c of COMMANDS) assert.ok(read('README.md').includes(c), `the README lists ${c}`);
});
