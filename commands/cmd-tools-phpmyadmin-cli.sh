#!/usr/bin/env bash

# Installed by the phpMyAdmin plugin (plugins.sh --install phpmyadmin); __WORKSPACE__ is the workspace it was
# installed into.
#
#
# The checks and the database of one site of the web database manager of this workspace, in its containers: say what
# the site is, run SQL on its server, load the test data again, show its log, say what the test databases hold, remove
# what a stopped test run left, add or cancel the default accounts. Nothing here runs on the host.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="phpmyadmin";

ARGPARSE_DESCRIPTION="Run SQL and the checks of a phpMyAdmin site of __WORKSPACE__: status, a query, the test data, its log, what it holds, a tidy-up, the default accounts"
# The args file comes with the plugin: core/scripts/plugins/phpmyadmin/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/phpmyadmin/args/arg-phpmyadmin-cli.sh || exit 1 ;

shift $#;

phpmyadmin_cli_tool ;
