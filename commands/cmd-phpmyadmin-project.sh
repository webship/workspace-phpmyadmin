#!/usr/bin/env bash

# workspace-name: phpMyAdmin (the web database manager, with the test databases)

# Installed by the phpMyAdmin plugin (plugins.sh --install phpmyadmin); __WORKSPACE__ is the workspace it was
# installed into.
#
#
# Build a site of the web database manager in containers: the official release archive of phpMyAdmin, in a project of
# type php at https://<name>.ddev.site, logging in to the project's own database server. With --install the cookie
# login, the configuration storage and the test data of the step pack (two made-up databases); with --add-users the
# default database accounts administrator, editor, viewer with their privileges.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="phpmyadmin";
distribution_title="phpMyAdmin";
distribution_webroot="public";

ARGPARSE_DESCRIPTION="Build a phpMyAdmin site in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/phpmyadmin/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/phpmyadmin/args/arg-phpmyadmin.sh || exit 1 ;

shift $#;

phpmyadmin_build ;
