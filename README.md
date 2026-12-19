# @webship.co/workspace-phpmyadmin

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-phpmyadmin) · [GitHub](https://github.com/webship/workspace-phpmyadmin) · [Issues](https://github.com/webship/workspace-phpmyadmin/issues) · [Releases](https://github.com/webship/workspace-phpmyadmin/releases) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

phpMyAdmin, the web database manager, for the [Webship Workspace](https://github.com/webship/workspace) dashboard: a
builder that makes a real site of the manager, in containers (the official release archive, checked against its SHA-256,
logging in with the cookie form to the project's own database server, with the test data of the step pack: two made-up
databases), a tool that runs SQL and the site's checks in its container, the default database accounts with their
privileges, the [step pack](https://github.com/webship/phpmyadmin-steps) wired into the workspace's testing setup, and
its AI items (two agents, a skill, a command and two prompts), each listed in the workspace folder of its kind.

The workspace is container-based (DDEV by default): a site of the manager is a row like any other, so the row menus the
core draws (start, stop, launch, clone, remove, tests) work on it unchanged. The plugin claims its sites with a file of
its own (`.ddev/config.phpmyadmin.yaml`), so the Tests menu of the row offers the plugin's test users (see
[The default accounts](#the-default-accounts)).

**This plugin or "Add phpMyAdmin"?** The MariaDB and MySQL plugins of the workspace add phpMyAdmin (the DDEV add-on)
beside another project, to look into that project's database. This plugin builds a site of the manager of its own, with
made-up data and accounts, to test the manager itself with webship-js. It needs neither of them; it suggests both.

It is made from the reference platform plugin, `@webship.co/workspace-wordpress`, and runs its site the way the
workspace's other PHP plugins do: a project of type php with the manager's code in the web container.

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require @webship.co/workspace-phpmyadmin --with-needs   # npm install into the dashboard
bash core/scripts/plugins.sh --activate phpmyadmin --with-needs                        # plugins.phpmyadmin in settings.yml
bash core/scripts/plugins.sh --install phpmyadmin                                      # commands, functions, args, test data, AI items
bash core/scripts/plugins.sh --configure phpmyadmin                                    # nothing to configure: it has no settings file
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require phpmyadmin --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The same four steps are buttons on the dashboard's **Settings → Plugins** page. `--install` is idempotent.
`--uninstall` removes what it placed; an AI item you edited stays. `--remove phpmyadmin` then takes the package out of
the dashboard.

Everything the plugin carries lands in the folder it belongs to, when that folder is an active workspace folder:

| What | Lands in |
| --- | --- |
| `cmd-phpmyadmin-project.sh`, `cmd-tools-phpmyadmin-cli.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The agents `phpmyadmin-site-builder`, `phpmyadmin-tester` | `ai-agents/` |
| The skill `phpmyadmin-scenarios` | `ai-skills/` |
| The command `/phpmyadmin-test` | `ai-commands/` |
| The prompts `phpmyadmin-build-and-test`, `phpmyadmin-scenarios-for-an-area` | `ai-prompts/` |

There they are listed like any other item of the folder, and installed into Claude Code from there.

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder and the tool: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there). The folder also carries `cmd-tools-testing.sh` and the Users tools this plugin's hooks answer to.
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its agents, its skill, its command and its prompts are placed in.

It suggests (`suggests`, said, never added) `mariadb` and `mysql`, the database plugins whose "Add phpMyAdmin" puts
the manager beside another project. It does not need them: a site of this plugin uses its own project's database server.

`--require` says so, `--activate` and `--install` stop until the workspace has what it needs, and `--with-needs` adds what is missing first:

```bash
bash core/scripts/plugins.sh --activate phpmyadmin --with-needs   # dev and the four AI folders are required, activated and installed first
bash core/scripts/plugins.sh --install phpmyadmin
```

Everything the builder runs for a site runs in containers, through the container tool the workspace already needs:
curl (which fetches the release archive), PHP, the database client and the database server are the containers'; openssl
on the machine makes the random secret and the control account's password. Its sites run on DDEV, the workspace's
default runtime; the builder does not offer the other runtimes of the workspace yet.

A site is light: a web and a database container, each capped at 1 GB, about 400 MB of memory in use together, on the
images the workspace's PHP projects share; the release archive is about 15 MB.

## What the package holds

| Path | What it is |
| --- | --- |
| `commands/cmd-phpmyadmin-project.sh` | The builder, in the Build list as **phpMyAdmin (the web database manager, with the test databases)**, installed into every sites folder |
| `commands/cmd-tools-phpmyadmin-cli.sh` | The checks and the database of a site: what the site is, SQL on its server, the test data again, its log, what it holds, a tidy-up, the default accounts |
| `scripts/functions/fun-phpmyadmin.sh` | The bash functions behind both, sourced by bootstrap once installed; the names the core's tools look for (`set_phpmyadmin_users`, `add_phpmyadmin_users`, `cancel_phpmyadmin_users`, `testing_configure_phpmyadmin`) |
| `scripts/args/arg-phpmyadmin.sh`, `arg-phpmyadmin-cli.sh` | Their argparse; the Build form draws the builder's flags from the first |
| `testing/site.feature` | The first feature a site gets when testing is set up |
| `testing/test-data.sql` | The test data of the step pack (`site/sql/test-data.sql` of `@webship-js/phpmyadmin-steps` 2.0.0), placed beside the functions |
| `ai/agents/phpmyadmin-site-builder.md` | The agent that builds and maintains sites with these commands |
| `ai/agents/phpmyadmin-tester.md` | The agent that writes and runs scenarios with the step pack |
| `ai/skills/phpmyadmin-scenarios/` | The skill: the step pack's phrases by area, the traps found on a real site, three example features |
| `ai/commands/phpmyadmin-test.md` | The slash command `/phpmyadmin-test <site>`: set up, match every step, run, report |
| `ai/prompts/phpmyadmin-build-and-test.md`, `phpmyadmin-scenarios-for-an-area.md` | Two prompts: whole launch commands for a new session |
| `src/index.ts` | `register(api)`: what the assistant is told about phpMyAdmin here |
| `features/phpmyadmin.feature` | Scenarios for the dashboard's own browser suite |

The test data is a copy of the step pack's own, so a build needs nothing from npm; the pack's CI proves the same data.

The `workspacePlugin` block in `package.json` is the manifest the installer reads.

## What is different from the reference

DDEV has no project type for this manager. The plugin keeps the shape of the reference and changes only this:

| | WordPress (the reference) | phpMyAdmin |
| --- | --- | --- |
| Project | `--project-type=wordpress` | `--project-type=php --docroot=public`, PHP 8.3, the project's database server (MariaDB by default, `--db-server mysql:8.0`) |
| Recognised by | The DDEV project type | The file `.ddev/config.phpmyadmin.yaml`: the release, whether the test data is in, and the plugin's claim on the project |
| Getting the code | `wp core download` | The official release archive (`phpMyAdmin-<release>-all-languages.tar.gz`), checked against its SHA-256 and unpacked in the web container |
| Install | `wp core install` | `--install`: `config.inc.php` (the cookie login to `db`, no password-less login, a random secret, the configuration storage from its own `sql/create_tables.sql` with a control account, the site's address, no version check, no error reports sent out, no sort kept between visits), then the test databases |
| Accounts | WP-CLI | Database accounts made with SQL as the server's root account in the web container, the password in a file only its owner reads (never on a command line) |
| Removing it | `ddev delete` | The same |
| Tests menu of the row | Reads the project type | The plugin's claim: the core offers the plugin's test users (`phpmyadmin`) |

No public domain and no account anywhere: the site answers at `https://<name>.ddev.site` through the container tool's
router. phpMyAdmin is under the GPL-2.0 licence.

## Users and privileges

The database accounts the plugin makes, the ones a scenario logs in as.

| User | Privileges | What they can do |
| --- | --- | --- |
| `administrator` | every privilege on every database, with GRANT OPTION | Everything, the user accounts pages too |
| `editor` | every privilege on `webship_shop` only | Rows, tables, import into `webship_shop` |
| `viewer` | SELECT and SHOW VIEW on `webship_shop` only | Reading; every change is refused by the server |

## The commands

Run them from a sites folder. `--help` is safe on both.

### Build a site

```bash
cd ~/workspace/dev
bash cmd-phpmyadmin-project.sh phpmyadminsite --install --add-users                          # the current release, 5.2.3, on MariaDB
bash cmd-phpmyadmin-project.sh phpmyadminsite --install --add-users --db-server mysql:8.0    # on MySQL 8.0
bash cmd-phpmyadmin-project.sh phpmyadminbare                                               # the release as it comes
```

| Flag | What it does |
| --- | --- |
| `--install` | The configuration (above) and the test data of the step pack: `webship_shop` (12 customers, 30 products, 8 orders, a view) and `webship_library` (5 books), all made up. Without it the release as it comes, its setup page waiting |
| `--add-users` | With `--install`: the database accounts administrator, editor and viewer |
| `--phpmyadmin-version <5.X.Y>` | The release of the archive, `5.2.3` (the current one) by default |
| `--db-server <type:version>` | The project's database server as DDEV names it (`mariadb:11.8`, `mysql:8.0`) |
| `--launch` | Open the site when it is ready |

The site answers at `https://phpmyadminsite.ddev.site`. A project of the same name is deleted first, with its database.
A build takes about two minutes.

### Work on a site

```bash
bash cmd-tools-phpmyadmin-cli.sh phpmyadminsite                                     # release, server, address, accounts
bash cmd-tools-phpmyadmin-cli.sh phpmyadminsite --query "SELECT COUNT(*) FROM webship_shop.products"
bash cmd-tools-phpmyadmin-cli.sh phpmyadminsite --data                              # the test databases made anew
bash cmd-tools-phpmyadmin-cli.sh phpmyadminsite --logs                              # the end of the web container's log
bash cmd-tools-phpmyadmin-cli.sh phpmyadminsite --counts                            # accounts, tables, rows and checksums
bash cmd-tools-phpmyadmin-cli.sh phpmyadminsite --tidy                              # what a stopped test run left behind
bash cmd-tools-phpmyadmin-cli.sh phpmyadminsite --add-users                         # the default accounts again
bash cmd-tools-phpmyadmin-cli.sh phpmyadminsite --cancel-users                      # remove them from the server
```

`--query` runs as the database server's root account in the web container; the statement goes in a file, not on a
command line.

### The default accounts

| Account | Privileges | Handle in the tests |
| --- | --- | --- |
| `administrator` | every privilege on every database, with GRANT OPTION | `administrator` |
| `editor` | every privilege on `webship_shop` | `editor` |
| `viewer` | SELECT and SHOW VIEW on `webship_shop` | `viewer` |

Each account has the password of the workspace's other default lists. They are made with SQL as the server's root
account in the web container; the password goes in a file only its owner reads, which is deleted right after (never on
a command line). **Cancel** removes them from the server (the data stays). They are for local sites and for tests.

The row's Tests menu offers **Add the test users** and **Cancel the test users** for a site this plugin claims: they
run the same list as

```bash
bash cmd-tools-add-users.sh phpmyadminsite phpmyadmin       # the core's tool, with the plugin's list
bash cmd-tools-cancel-users.sh phpmyadminsite phpmyadmin
```

A site built without `--install` has not the test data: adding the accounts says so and changes nothing.

### Test a site

```bash
bash cmd-tools-testing.sh phpmyadminsite                  # webship-js, the step pack, the users registry, a first feature
bash cmd-tools-testing.sh phpmyadminsite --run            # run the suite in the container
bash cmd-tools-testing.sh phpmyadminsite --run --path tests/features/site.feature
```

`cmd-tools-testing.sh` is the workspace's own. For a site of this plugin it also adds `@webship-js/phpmyadmin-steps`
to `package.json`, lists its step definitions in `cucumber.js` after webship-js's own, writes the browser messages
that are not the site's fault (error statuses, and the frame of the "Import" tab that the site's X-Frame-Options header
refuses), the users registry (the handles above, overridable with `CMS_<HANDLE>_USERNAME` and `_PASSWORD`), the tags
that keep the pack's assertions that must fail out of a normal run, and the site's address in place of the starter's
`http://localhost:8080`. It places `tests/features/site.feature` when the project has none, and makes sure the default
accounts are on a site with the test data. Run it again and it adds what is missing and keeps what you changed.

A scenario of your own reads like this one, from the step pack's phrases (the skill `phpmyadmin-scenarios` lists them
by area):

```gherkin
Feature: The shop's data
  Scenario: A reader finds a customer
    Given I am a logged in user with the "viewer" user
    When I open the "webship_shop" database
    And I run the SQL query "SELECT name, city FROM customers WHERE city = 'Oslo'"
    Then the results should count 1 row in all
    And the "city" of the row with "Dina Moreau" should be "Oslo"
```

`tests/features/site.feature` and the features of the step pack pass on a site built with `--install --add-users`.

## The AI items

`ai/` in the package holds one folder per kind, the manifest's `ai` block names each item, and `--install` places
it in the workspace folder of that kind.

| Kind | Item | Use it to |
| --- | --- | --- |
| Agent | `phpmyadmin-site-builder` | Build, maintain or remove a site with the commands above, in containers only |
| Agent | `phpmyadmin-tester` | Set the testing stack up, look at the pages in the Playwright MCP browser first, write scenarios from the pack's steps and run them; it never creates an account in a suite and never writes a platform name into a step phrase |
| Skill | `phpmyadmin-scenarios` | Write a scenario from phrases that exist: the pack's steps by area, the handles of the users registry, the traps found on a real site, and three features that pass on a site with the test data and the default accounts |
| Command | `/phpmyadmin-test <site> [feature or @tag]` | Run the suite of a site from inside a session: set up when missing, match every step, run, report what failed and why |
| Prompt | `phpmyadmin-build-and-test` | Start a session that builds a site, says what it is, sets the testing stack up and runs the first feature |
| Prompt | `phpmyadmin-scenarios-for-an-area` | Start a session that writes and runs the scenarios of one area of a site |

After `--install` each is in its folder on the dashboard. **Install** there puts an agent, a skill or a command
into Claude Code (`~/.claude/agents`, `~/.claude/skills`, `~/.claude/commands`), or from the command line:

```bash
cd ~/workspace/ai-agents   && bash cmd-tools-ai-items.sh phpmyadmin-tester --install
cd ~/workspace/ai-skills   && bash cmd-tools-ai-items.sh phpmyadmin-scenarios --install
cd ~/workspace/ai-commands && bash cmd-tools-ai-items.sh phpmyadmin-test --install
```

A prompt is not installed: it is the whole `claude …` launch command of a new session, and the dashboard's
**New screen** form lists it as a template. By hand, fill the placeholders in and run the command of the file from
the folder it names.

The items are written for any AI CLI, with Claude Code as the default shape: the frontmatter and the file layout
are Claude Code's, the body of each item is plain Markdown that names no tool or feature of one CLI, a command says
in words what its arguments are, and the text between the triple quotes of a prompt can be given to another AI CLI
as it is.

Every step phrase the items show is checked against the definitions of the step pack and of webship-js
(`tests/fixtures/step-definitions.txt`), and every command and flag against the plugin's own.

## Develop it

```bash
npm install     # builds dist/ (TypeScript)
npm run lint
npm test        # the manifest, the commands, the AI items, the functions against a scaffolded project
```

CI runs the same on Node.js 24 and 26, parses every shell script, and runs the plugin's `features/phpmyadmin.feature`
against a dashboard with this plugin installed (`webship/workspace/.github/workflows/plugin-browser-suite.yml`).

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic the plugin's menus, pages and settings labels are in Arabic; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.
