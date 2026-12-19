/**
 * phpMyAdmin for Webship Workspace: a platform plugin.
 *
 * What the package carries is placed by the installer from the manifest: the builder and the CLI tool in the sites
 * folders, their functions and argparse under core/scripts/plugins/phpmyadmin/ (with the first feature of a site and
 * the test data), and its AI items (ai/ in this package) in the folder of their kind: the agents in AI Agents, the
 * skill in AI Skills, the command in AI Commands, the prompts in AI Prompts. The dashboard needs nothing drawn for it:
 * the builder is in the Build list because it is a cmd-*-project.sh, the row menus are the core's, the AI items are
 * listed like any other. What register() adds is what the assistant is told.
 *
 * Everything the dashboard is asked for goes through `api`; this package requires nothing from the dashboard's own
 * files, so it can be installed from npm and removed without a trace.
 */

import type { PluginApi } from '@webship.co/workspace-plugin-api';

/**
 * The plugin's name. A site of the web database manager is a DDEV project of type php: the plugin claims it with
 * .ddev/config.phpmyadmin.yaml, and the core's tools call its functions under phpmyadmin.
 */
export const PLATFORM = 'phpmyadmin';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-phpmyadmin-project.sh', 'cmd-tools-phpmyadmin-cli.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['phpmyadmin-site-builder', 'phpmyadmin-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['phpmyadmin-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['phpmyadmin-test'];

/** The prompts the installer places in the AI Prompts folder: each a whole launch command for a new session. */
export const PROMPTS = ['phpmyadmin-build-and-test', 'phpmyadmin-scenarios-for-an-area'];

/** What the assistant is told about phpMyAdmin in this workspace. */
export function assistantContext(): string {
  return [
    'phpMyAdmin (a plugin, @webship.co/workspace-phpmyadmin): a site of the web database manager is built with',
    '`bash cmd-phpmyadmin-project.sh <name> --install --add-users` from a sites folder (dev, test, sandboxes, demos):',
    'the official release archive (5.2.3 by default, with `--phpmyadmin-version`; checked against its SHA-256) in a DDEV project of type php',
    'with the public docroot (PHP 8.3, the project\'s own database server: DDEV\'s MariaDB, or `--db-server mysql:8.0`; each container capped at 1 GB) at https://<name>.ddev.site.',
    '`--install` configures the cookie login to that server and the configuration storage, and loads the test data of the step pack @webship-js/phpmyadmin-steps:',
    'the made-up databases webship_shop (customers, products, orders, a view) and webship_library (books);',
    '`--add-users` makes the database accounts administrator (every privilege, with GRANT OPTION), editor (every privilege on webship_shop) and viewer (SELECT and SHOW VIEW on webship_shop), with the workspace\'s shared password.',
    '`bash cmd-tools-phpmyadmin-cli.sh <name>` says what the site is; `--query "<sql>"` runs SQL on its server as root in the web container,',
    '`--data` loads the test data again, `--logs` shows its log, `--counts` says what the test databases hold (rows and checksums),',
    '`--tidy` removes what a stopped test run left, `--add-users` and `--cancel-users` manage the default accounts.',
    '`bash cmd-tools-testing.sh <name>` sets up webship-js with the database manager step pack; `--run` runs the suite.',
    'To add the manager to another project instead (the DDEV add-on), use the MariaDB or MySQL plugin\'s "Add phpMyAdmin".',
    `For database manager work, hand over to the agents ${AGENTS.map((a) => `\`${a}\``).join(' and ')}.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <site>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'Only the open-source release: never a paid service or a sign-in to any service.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
