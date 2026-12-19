---
description: Test a site of phpMyAdmin, the web database manager, in the Webship Workspace with webship-js and its step pack — set the testing stack up when it is missing, match every step, run the suite (or one feature, or one tag) in the site's container, and report what failed and why.
argument-hint: '<site> [tests/features/<name>.feature | @tag]'
---

# /phpmyadmin-test

Test the database manager site named in: `$ARGUMENTS`

`$ARGUMENTS` stands for what was typed after the command. An AI CLI that does not fill it in
reads the same from the request: the name of the site, then, if anything, one feature path or one
tag.

The first word is the site (its folder name in a sites folder of the workspace). What follows, if
anything, narrows the run: a path that starts with `tests/features/` is one feature (or one folder
of features), a word that starts with `@` is a tag expression. With nothing after the site, the whole
suite runs. With no site at all, stop and ask for one: list the candidates with
`ls -d ~/workspace/*/*/.ddev/config.phpmyadmin.yaml`.

The workspace is container-based (DDEV by default) and everything below runs in the project's
containers through the workspace's own command. Never run `npx cucumber-js`, `npx playwright`, `node`
or the site's own tools on the host for a site.

## 1. Find the site

```bash
ls -d ~/workspace/*/<site>/.ddev/config.phpmyadmin.yaml
```

Work from that sites folder (`cd ~/workspace/<folder>`). A site built without `--install` is the release as it comes, its
setup page waiting, with no test databases and no default accounts: nothing can be tested. Say so, and name
`bash cmd-phpmyadmin-project.sh <site> --install --add-users` (it rebuilds the site from nothing).

## 2. Set the testing stack up, when it is missing

```bash
bash cmd-tools-testing.sh <site>
```

It adds webship-js, the database manager step pack, the browser messages that are not the site's fault, the tags that
keep the pack's must-fail lane out of a normal run, the users registry (`administrator`, `editor`, `viewer`) and `tests/features/site.feature`. A project that has `cucumber.js` already
keeps it; the setup adds only what is missing.

## 3. Match every step

```bash
bash cmd-tools-testing.sh <site> --dry-run
```

Every step must match exactly one definition. An undefined step is a phrase that does not exist: find
the real one in the pack's README or in the `phpmyadmin-scenarios` skill, never invent a step.

## 4. Run

```bash
bash cmd-tools-phpmyadmin-cli.sh <site> --counts                              # what the site holds before
bash cmd-tools-testing.sh <site> --run                                     # the whole suite
bash cmd-tools-testing.sh <site> --run --path tests/features/site.feature  # one feature
bash cmd-tools-testing.sh <site> --run --tags @rows                    # one tag
bash cmd-tools-phpmyadmin-cli.sh <site> --counts                              # and after: the same lines
```

## 5. Report

The scenarios and steps that passed and failed, then for each failure: the step, its message and
hint, the screenshot the run kept, and what it means (a defect of the site, a scenario to fix, or a stopped run that
left a row "Webship test …" or a table `webship_test_…` behind, which `cmd-tools-phpmyadmin-cli.sh <site> --tidy`
removes), and
whether the counts before and after agree. A suite never creates an account or changes a password, never writes a password into
a feature file, and never writes a platform name into a step phrase. For writing or fixing scenarios, use
the `phpmyadmin-scenarios` skill or hand over to the `phpmyadmin-tester` agent; for changing the site, to
`phpmyadmin-site-builder`.

Before you write or change a scenario, or read a failed run, read the book *Automated Functional
Testing Recipes* (its `README.md`, then the matching chapter):
`.claude/automated-functional-testing-recipes/` in the project,
`~/.claude/automated-functional-testing-recipes/`, or
https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes
