#!/usr/bin/env bash

# phpMyAdmin for the Webship Workspace: build a site of the web database manager from its official release archive,
# logging in with the cookie form to the project's own database server, with the test data of the step pack (two
# made-up databases) and the default database accounts, run SQL and the site's checks in its containers, and wire its
# step pack into the testing setup.
#
# Placed by `plugins.sh --install phpmyadmin` in core/scripts/plugins/phpmyadmin/functions/, where bootstrap sources it
# after the core's own functions. Everything runs in containers (DDEV by default: `ddev exec mysql -h db …`), never on
# the host. Only the open-source release: no paid service, no sign-in to any service, no version check, no error
# reports sent out.
#
# DDEV has no project type for this manager, so a site of this plugin is a project of type php that the plugin claims
# with a file of its own (.ddev/config.phpmyadmin.yaml, written by the builder: the release and whether the test data
# is in), and four names are the ones the core's tools look for:
#   set_phpmyadmin_users          the default accounts                           (cmd-tools-add-users.sh <project> phpmyadmin)
#   add_phpmyadmin_users          make them on the database server               (the same tool, and --add-users of the builder)
#   cancel_phpmyadmin_users       remove them again                              (cmd-tools-cancel-users.sh <project> phpmyadmin)
#   testing_configure_phpmyadmin  the step pack in the testing stack             (cmd-tools-testing.sh <project>)
#
# The accounts are database accounts: the manager logs in to the server with them. Their privileges are on the test
# databases of the step pack, so they need the test data (--install).

# The step pack a site is tested with, and the release line it is required at.
readonly PHPMYADMIN_STEPS_PACKAGE='@webship-js/phpmyadmin-steps';
readonly PHPMYADMIN_STEPS_VERSION='^2.0.0';

# The release the builder installs when none is asked for, the docroot in the project, and the test databases.
readonly PHPMYADMIN_DEFAULT_VERSION='5.2.3';
readonly PHPMYADMIN_DOCROOT='public';
readonly PHPMYADMIN_DATABASES='webship_shop webship_library';

# The default accounts, the ones a scenario logs in as, each with its privileges: administrator (every privilege on
# every database, with GRANT OPTION: the user accounts pages), editor (every privilege on webship_shop only), viewer
# (SELECT and SHOW VIEW on webship_shop only). Accounts are configuration: a test suite never creates or deletes one.
function set_phpmyadmin_users() {
  users=(administrator editor viewer);
  local user ;
  for user in "${users[@]}" ; do
    printf -v "user_${user}_name" '%s' "${user}" ;
    printf -v "user_${user}_mail" '%s' "${user}@example.com" ;
    printf -v "user_${user}_password" '%s' 'dD.123123ddd' ;
  done
  user_administrator_role='every privilege on every database, with GRANT OPTION';
  user_editor_role='every privilege on webship_shop';
  user_viewer_role='SELECT and SHOW VIEW on webship_shop';
}

# Is this folder a site of this plugin? The builder leaves .ddev/config.phpmyadmin.yaml in it.
function phpmyadmin_is_project() {
  [ -f "$1/.ddev/config.phpmyadmin.yaml" ] ;
}

# Go to the project a tool was asked about, or say why not.
function phpmyadmin_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." ;
    return 1 ;
  fi
  if ! phpmyadmin_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not a database manager site of this plugin (it has no .ddev/config.phpmyadmin.yaml)." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# Was the site built with the configuration and the test data (--install)?
function phpmyadmin_is_installed() {
  grep -q '^  - PHPMYADMIN_TEST_DATA=true$' "${1:-.}/.ddev/config.phpmyadmin.yaml" 2>/dev/null ;
}

# Start the project when it is not running.
function phpmyadmin_up() {
  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    ddev start -y < /dev/null || return 1 ;
  fi
}

# The plugin's claim on the project, and what the web container is told: the release and whether the test data is in.
# Also a memory cap for the web and database containers.
function phpmyadmin_write_ddev_config() {
  local project_path="$1" version="$2" install="$3" ;
  cat > "${project_path}/.ddev/config.phpmyadmin.yaml" <<YAMLEOF
# The claim of the workspace's phpMyAdmin plugin on this project (a site of the web database manager from its official
# release archive). Written by the builder of the workspace; build again rather than editing by hand.
web_environment:
  - PHPMYADMIN_VERSION=${version}
  - PHPMYADMIN_TEST_DATA=${install}
YAMLEOF
  cat > "${project_path}/.ddev/docker-compose.phpmyadmin-memory.yaml" <<YAMLEOF
# The memory cap of the containers of this site (written by the builder of the workspace).
services:
  web:
    mem_limit: 1g
  db:
    mem_limit: 1g
YAMLEOF
}

# Run SQL as the database server's root account, from the web container: a file of the project (its path from the
# project folder) or a statement.
function phpmyadmin_sql_file() {
  ddev exec "mysql -h db -uroot -proot < $1" < /dev/null ;
}
function phpmyadmin_sql() {
  ddev exec "mysql -h db -uroot -proot $*" < /dev/null ;
}

# The official release archive, checked against its published SHA-256, unpacked into the docroot.
function phpmyadmin_download() {
  local version="$1" ;
  ddev exec "set -e; cd /tmp; base=https://files.phpmyadmin.net/phpMyAdmin/${version}/phpMyAdmin-${version}-all-languages.tar.gz;
    curl -fsSL --retry 3 \$base -o app.tgz; curl -fsSL --retry 3 \$base.sha256 -o app.sha256;
    test \"\$(sha256sum app.tgz | cut -d' ' -f1)\" = \"\$(cut -d' ' -f1 app.sha256)\";
    rm -rf /var/www/html/${PHPMYADMIN_DOCROOT}; mkdir -p /var/www/html/${PHPMYADMIN_DOCROOT};
    tar xzf app.tgz --strip-components=1 -C /var/www/html/${PHPMYADMIN_DOCROOT}; rm app.tgz app.sha256" < /dev/null ;
}

# config.inc.php: the cookie login to the project's database server (no password-less login), a random secret, the
# configuration storage (the release's own sql/create_tables.sql and a control account with a random password), the
# site's address (its HTTPS ends at the router), no version check, no error reports sent out, no sort kept between
# visits. The passwords go to the containers in files only their owner reads, never on a command line.
function phpmyadmin_configure() {
  local base_url="$1" ;
  local blowfish control ;
  blowfish="$(openssl rand -hex 32)" || return 1 ;
  control="$(openssl rand -hex 16)" || return 1 ;
  ( umask 077 ; cat > .webship-config.inc.php <<PHPEOF
<?php
// Written by the builder of the Webship Workspace's phpMyAdmin plugin.
declare(strict_types=1);

\$cfg['blowfish_secret'] = sodium_hex2bin('${blowfish}');

\$i = 1;
\$cfg['Servers'][\$i]['auth_type'] = 'cookie';
\$cfg['Servers'][\$i]['host'] = 'db';
\$cfg['Servers'][\$i]['compress'] = false;
\$cfg['Servers'][\$i]['AllowNoPassword'] = false;
\$cfg['Servers'][\$i]['controluser'] = 'pma';
\$cfg['Servers'][\$i]['controlpass'] = '${control}';
\$cfg['Servers'][\$i]['pmadb'] = 'phpmyadmin';
foreach (['bookmarktable' => 'bookmark', 'relation' => 'relation', 'table_info' => 'table_info',
  'table_coords' => 'table_coords', 'pdf_pages' => 'pdf_pages', 'column_info' => 'column_info', 'history' => 'history',
  'table_uiprefs' => 'table_uiprefs', 'tracking' => 'tracking', 'userconfig' => 'userconfig', 'recent' => 'recent',
  'favorite' => 'favorite', 'users' => 'users', 'usergroups' => 'usergroups', 'navigationhiding' => 'navigationhiding',
  'savedsearches' => 'savedsearches', 'central_columns' => 'central_columns',
  'designer_settings' => 'designer_settings', 'export_templates' => 'export_templates'] as \$key => \$table) {
  \$cfg['Servers'][\$i][\$key] = 'pma__' . \$table;
}

// The address behind the project's router (it ends HTTPS), so the manager does not warn of an HTTPS mismatch.
\$cfg['PmaAbsoluteUri'] = '${base_url}/';
\$cfg['TempDir'] = '/tmp';
\$cfg['VersionCheck'] = false;
\$cfg['SendErrorReports'] = 'never';
\$cfg['ShowChgPassword'] = true;
// A sort chosen in a grid is not kept for the next visit, so every test run starts from the order of the table.
\$cfg['RememberSorting'] = false;
PHPEOF
  ) || return 1 ;
  mv .webship-config.inc.php "${PHPMYADMIN_DOCROOT}/config.inc.php" && chmod 0640 "${PHPMYADMIN_DOCROOT}/config.inc.php" || return 1 ;
  ( umask 077 ; printf "DROP USER IF EXISTS 'pma'@'%%';\nCREATE USER 'pma'@'%%' IDENTIFIED BY '%s';\nGRANT SELECT, INSERT, UPDATE, DELETE ON \`phpmyadmin\`.* TO 'pma'@'%%';\n" "${control}" > .webship-control.sql ) || return 1 ;
  phpmyadmin_sql_file "${PHPMYADMIN_DOCROOT}/sql/create_tables.sql" || { rm -f .webship-control.sql ; return 1 ; } ;
  phpmyadmin_sql_file .webship-control.sql ;
  local status=$? ;
  rm -f .webship-control.sql ;
  return ${status} ;
}

# The test data of the step pack (two made-up databases), from the copy this plugin places beside its functions.
function phpmyadmin_load_data() {
  local data="${WORKSPACE_SCRIPTS}/plugins/phpmyadmin/test-data.sql" ;
  [ -f "${data}" ] || { echo "The test data (${data}) is not there: install the plugin again." ; return 1 ; } ;
  cp "${data}" .webship-test-data.sql || return 1 ;
  phpmyadmin_sql_file .webship-test-data.sql ;
  local status=$? ;
  rm -f .webship-test-data.sql ;
  return ${status} ;
}

# Make the default accounts with their privileges (an account that is there is made again). The password goes in a
# file only its owner reads, which this function deletes.
function phpmyadmin_make_accounts() {
  local password="$1" q ;
  q="${password//\\/\\\\}"; q="${q//\'/\\\'}" ;
  ( umask 077 ; {
    for user in administrator editor viewer ; do
      echo "DROP USER IF EXISTS '${user}'@'%';" ;
      echo "CREATE USER '${user}'@'%' IDENTIFIED BY '${q}';" ;
    done
    echo "GRANT ALL PRIVILEGES ON *.* TO 'administrator'@'%' WITH GRANT OPTION;" ;
    echo "GRANT ALL PRIVILEGES ON \`webship_shop\`.* TO 'editor'@'%';" ;
    echo "GRANT SELECT, SHOW VIEW ON \`webship_shop\`.* TO 'viewer'@'%';" ;
    echo "FLUSH PRIVILEGES;" ;
  } > .webship-accounts.sql ) || return 1 ;
  phpmyadmin_sql_file .webship-accounts.sql ;
  local status=$? ;
  rm -f .webship-accounts.sql ;
  return ${status} ;
}

# What the test databases hold: the accounts, the tables, the rows and the checksum of each table (to compare test runs).
function phpmyadmin_counts() {
  phpmyadmin_sql -N -e "\"SELECT CONCAT('account ', user) FROM mysql.user WHERE user IN ('administrator','editor','viewer') ORDER BY user;
    SELECT CONCAT('table ', table_schema, '.', table_name) FROM information_schema.tables
      WHERE table_schema IN ('webship_shop','webship_library') ORDER BY table_schema, table_name;
    SELECT CONCAT('rows webship_shop.customers ', COUNT(*)) FROM webship_shop.customers;
    SELECT CONCAT('rows webship_shop.products ', COUNT(*)) FROM webship_shop.products;
    SELECT CONCAT('rows webship_shop.orders ', COUNT(*)) FROM webship_shop.orders;
    SELECT CONCAT('rows webship_library.books ', COUNT(*)) FROM webship_library.books;\"" || return 1 ;
  phpmyadmin_sql -N -e "\"CHECKSUM TABLE webship_shop.customers, webship_shop.products, webship_shop.orders, webship_library.books\"" | sed 's/^/checksum /' ;
}

# Remove what a stopped test run left behind: the webship_test_* tables and the rows named "Webship test …".
function phpmyadmin_tidy() {
  local table ;
  for table in $(phpmyadmin_sql -N -e "\"SELECT CONCAT(table_schema, '.', table_name) FROM information_schema.tables WHERE table_name LIKE 'webship\\_test\\_%'\"") ; do
    phpmyadmin_sql -e "\"DROP TABLE IF EXISTS ${table}\"" && echo "Dropped ${table}" ;
  done
  phpmyadmin_sql -e "\"DELETE FROM webship_shop.customers WHERE name LIKE 'Webship test%'; DELETE FROM webship_shop.products WHERE name LIKE 'Webship test%'; DELETE FROM webship_library.books WHERE title LIKE 'Webship test%';\"" || return 1 ;
  echo "Tidy: done" ;
}

# The release the site runs, and its database server.
function phpmyadmin_versions() {
  local version database ;
  version="$(sed -n 's/^  - PHPMYADMIN_VERSION=//p' .ddev/config.phpmyadmin.yaml)" ;
  database="$(ddev describe -j 2>/dev/null | python3 -c "import json,sys; d=json.load(sys.stdin)['raw']; print(d.get('database_type','') + ' ' + d.get('database_version',''))" 2>/dev/null)" ;
  echo "phpMyAdmin ${version:-(unknown)}${database:+ on ${database}}" ;
}

# Build a site from nothing: the project and the release; with --install the configuration and the test data of the
# step pack (the databases webship_shop and webship_library), with --add-users the default database accounts.
function phpmyadmin_build() {
  trim_project_name ;
  local base_url="https://${PROJECT_NAME}.ddev.site" ;
  local version="${PHPMYADMIN_VERSION:-${PHPMYADMIN_DEFAULT_VERSION}}" ;
  local database="${DB_SERVER:-}" ;
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;
  local install='false' ;

  if ! [[ "${version}" =~ ^5\.[0-9]+\.[0-9]+$ ]] ; then
    echo "--phpmyadmin-version takes a release of the 5 line such as ${PHPMYADMIN_DEFAULT_VERSION} (the default), not ${version}. Nothing was changed." ;
    exit 1 ;
  fi
  if [ -n "${database}" ] && ! [[ "${database}" =~ ^(mariadb|mysql):[0-9]+\.[0-9]+$ ]] ; then
    echo "--db-server takes a server and its version, such as mariadb:11.8 or mysql:8.0, not ${database}. Nothing was changed." ;
    exit 1 ;
  fi
  if [ "${ADD_USERS}" == 'yes' ] && [ "${INSTALL}" != 'yes' ] ; then
    echo "--add-users needs --install: the default accounts get their privileges on the test databases." ;
    exit 1 ;
  fi
  if [ ${#PROJECT_NAME} -gt 40 ] || ! [[ "${PROJECT_NAME}" =~ ^[a-z0-9][a-z0-9-]*$ ]] ; then
    echo "The project name ${PROJECT_NAME} must be small letters, digits and dashes (its address and its containers take it). Nothing was changed." ;
    exit 1 ;
  fi
  [ "${INSTALL}" == 'yes' ] && install='true' ;

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;

  # A project of the same name goes first, with its containers and volumes.
  drop_database ;
  rm -rf "${PROJECT_NAME}" ;
  mkdir -p "${PROJECT_NAME}/${PHPMYADMIN_DOCROOT}" ;
  cd "${project_path}" || exit 1 ;

  local database_arg=() ;
  [ -n "${database}" ] && database_arg=(--database="${database}") ;
  ddev config --project-type=php --docroot=${PHPMYADMIN_DOCROOT} --project-name=${PROJECT_NAME} --php-version=8.3 \
    --nodejs-version=$(ddev_nodejs_version) "${database_arg[@]}" < /dev/null || exit 1 ;
  phpmyadmin_write_ddev_config "${project_path}" "${version}" "${install}" || exit 1 ;
  ddev_up start -y < /dev/null || exit 1 ;

  echo "The official release archive ${version}, checked against its SHA-256." ;
  phpmyadmin_download "${version}" || { echo "The release ${version} could not be downloaded or did not match its SHA-256." ; exit 1 ; } ;

  if [ "${INSTALL}" == 'yes' ] ; then
    set_phpmyadmin_users ;
    echo "The configuration: the cookie login to the project's database server, the configuration storage." ;
    phpmyadmin_configure "${base_url}" || { echo "The configuration failed." ; exit 1 ; } ;
    echo "The test data: the databases ${PHPMYADMIN_DATABASES}." ;
    phpmyadmin_load_data || { echo "The test data could not be loaded." ; exit 1 ; } ;
    if [ "${ADD_USERS}" == 'yes' ] ; then
      phpmyadmin_make_accounts "${user_administrator_password}" || { echo "The default accounts could not be made." ; exit 1 ; } ;
    fi
  fi

  echo "${doc_name} ${PROJECT_NAME} has been built: $(phpmyadmin_versions), at ${base_url}." ;
  if [ "${INSTALL}" == 'yes' ] && [ "${ADD_USERS}" == 'yes' ] ; then
    echo "The default accounts: administrator, editor, viewer (database accounts, the workspace's shared password)." ;
  elif [ "${INSTALL}" == 'yes' ] ; then
    echo "No default accounts yet: add them with cmd-tools-phpmyadmin-cli.sh ${PROJECT_NAME} --add-users (DDEV's own db account logs in meanwhile)." ;
  else
    echo "The release as it comes (built without --install): its setup page waits at ${base_url}/setup/." ;
  fi
  users=() ;

  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch "${base_url}" ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Make the default accounts on the database server, with their privileges.
function add_phpmyadmin_users() {
  phpmyadmin_enter_project || return 1 ;
  if ! phpmyadmin_is_installed ; then
    echo "${PROJECT_NAME} has not the test data (it was built without --install): build it again with --install." ;
    cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ;
  fi
  local user user_name user_role ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_role="user_${user}_role";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo "  User password: the workspace's shared password";
    echo "     Privileges: ${!user_role}";
    echo " ================================================================= ";
  done
  local status=0 password="user_${users[0]}_password" ;
  phpmyadmin_up || status=1 ;
  phpmyadmin_make_accounts "${!password}" || status=1 ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

# Remove the default accounts from the database server (the data they changed stays).
function cancel_phpmyadmin_users() {
  phpmyadmin_enter_project || return 1 ;
  local user user_name ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo " ================================================================= ";
  done
  local status=0 ;
  phpmyadmin_up || status=1 ;
  phpmyadmin_sql -e "\"DROP USER IF EXISTS 'administrator'@'%', 'editor'@'%', 'viewer'@'%'; FLUSH PRIVILEGES;\"" || status=1 ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

# What cmd-tools-phpmyadmin-cli.sh does: the first of --query, --data, --logs, --counts, --tidy, --add-users,
# --cancel-users that was asked for; with none of them, what the site is.
function phpmyadmin_cli_tool() {
  trim_project_name ;
  phpmyadmin_enter_project || exit 1 ;
  phpmyadmin_up || exit 1 ;

  if [ ! "${QUERY}" == '_none_' ] ; then
    ( umask 077 ; printf '%s\n' "${QUERY}" > .webship-query.sql ) || exit 1 ;
    ddev exec "mysql -h db -uroot -proot --table < .webship-query.sql" < /dev/null ;
    local status=$? ;
    rm -f .webship-query.sql ;
    exit ${status} ;
  fi

  if [ "${DATA}" == 'yes' ] ; then
    phpmyadmin_load_data && echo "The test data is loaded again (${PHPMYADMIN_DATABASES})." ;
  elif [ "${LOGS}" == 'yes' ] ; then
    ddev logs -s web --tail 200 < /dev/null ;
  elif [ "${COUNTS}" == 'yes' ] || [ "${TIDY}" == 'yes' ] ; then
    if phpmyadmin_is_installed ; then
      if [ "${TIDY}" == 'yes' ] ; then phpmyadmin_tidy ; else phpmyadmin_counts ; fi
    else
      echo "${PROJECT_NAME} has not the test data (it was built without --install)." ;
    fi
  elif [ "${ADD_USERS}" == 'yes' ] ; then
    set_phpmyadmin_users ;
    add_phpmyadmin_users ;
  elif [ "${CANCEL_USERS}" == 'yes' ] ; then
    set_phpmyadmin_users ;
    cancel_phpmyadmin_users ;
  else
    echo "${doc_name}/${PROJECT_NAME}: $(phpmyadmin_versions)" ;
    echo "  the site:            https://${PROJECT_NAME}.ddev.site" ;
    if phpmyadmin_is_installed ; then
      echo "  the test databases:  ${PHPMYADMIN_DATABASES} (the accounts: administrator, editor, viewer, the workspace's shared password)" ;
    else
      echo "  the release as it comes (built without --install): no configuration, no test data, no accounts" ;
    fi
  fi
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The step pack in the testing stack of a site of this plugin. The core's testing_configure calls this in the project
# folder once webship-js is scaffolded and before the dependencies are installed; for a project that is not one of this
# plugin's it changes nothing.
#
# It adds the pack to package.json, lists its step definitions in cucumber.js after webship-js's own, gives cucumber.js
# the tags that keep the pack's assertions that must fail out of a normal run, the browser messages that are not the
# site's fault, and the users registry of the default accounts (a handle a scenario reads, mapped to an account), and
# writes a first feature when the project has none of its own. Every part is skipped when it is already there, so a
# second run adds what the first missed and never resets a suite.
function testing_configure_phpmyadmin() {
  local project_path="$1";
  phpmyadmin_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  phpMyAdmin: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the database manager step pack (${PHPMYADMIN_STEPS_PACKAGE} ${PHPMYADMIN_STEPS_VERSION}).";
  set_phpmyadmin_users ;
  local registry="" user user_password ;
  for user in "${users[@]}" ; do
    user_password="user_${user}_password";
    registry="${registry}${user}|${!user_password}"$'\n' ;
  done

  local site_name ;
  site_name="$(sed -n 's/^name:[[:space:]]*"\{0,1\}\([A-Za-z0-9._-]*\)"\{0,1\}[[:space:]]*$/\1/p' "${project_path}/.ddev/config.yaml" | head -n 1)" ;

  python3 - "${project_path}" "${PHPMYADMIN_STEPS_PACKAGE}" "${PHPMYADMIN_STEPS_VERSION}" 'CMS' "${registry}" "https://${site_name:-${PROJECT_NAME}}.ddev.site" <<'PYEOF' || return 1
import json, re, sys

project, pack, version, prefix, registry, address = sys.argv[1:7]

# package.json: the pack as a dev dependency, at the release line this plugin was proven on.
pkg_file = project + '/package.json'
pkg = json.load(open(pkg_file))
if pack not in pkg.get('dependencies', {}) and pack not in pkg.get('devDependencies', {}):
    pkg.setdefault('devDependencies', {})[pack] = version
    open(pkg_file, 'w').write(json.dumps(pkg, indent=4) + '\n')
    print('  package.json: %s %s' % (pack, version))

cucumber_file = project + '/cucumber.js'
src = open(cucumber_file).read()
before = src

if ('node_modules/%s/' % pack) not in src:
    line = "'node_modules/%s/tests/step-definitions/**/*.js'," % pack
    core = re.search(r"^([ \t]*)'node_modules/webship-js/tests/step-definitions/[^']*',.*$", src, re.M)
    opening = re.search(r"^([ \t]*)require:[ \t]*\[[ \t]*$", src, re.M)
    if core:
        src = src[:core.end()] + '\n' + core.group(1) + line + src[core.end():]
    elif opening:
        src = src[:opening.end()] + '\n' + opening.group(1) + '  ' + line + src[opening.end():]
    else:
        sys.exit("  cucumber.js has no require list this can add to. Add this line to it:\n    " + line)
    print('  cucumber.js: the step definitions of %s' % pack)

if not re.search(r"^[ \t]*tags:", src, re.M):
    default = re.search(r"^([ \t]*)default:[ \t]*\{[ \t]*$", src, re.M)
    if default:
        pad = default.group(1) + '  '
        block = [
            pad + "// The pack's assertions that must fail are no part of a normal run.",
            pad + "tags: process.env.CUCUMBER_TAGS || 'not @wip and not @must-fail',",
        ]
        src = src[:default.end()] + '\n' + '\n'.join(block) + src[default.end():]
        print('  cucumber.js: the tags that keep the assertions that must fail out of a normal run')

world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
if not world:
    sys.exit("  cucumber.js has no worldParameters block to add the users registry to.")
pad = world.group(1) + '  '
additions = []
if not re.search(r"^[ \t]*javascript:", src, re.M):
    additions += [
        pad + "// Left out: the browser logs \"Failed to load resource ... status of N\" for a page that answers with an error",
        pad + "// status, and the \"Import\" tab sends its file through a frame of its own that the site's X-Frame-Options",
        pad + "// header refuses to show (the import itself goes through).",
        pad + "javascript: { mode: process.env.WEBSHIP_JS_ERROR_MODE || 'warn', levels: ['error'], ignore: 'status of (400|403|404|500)|X-Frame-Options', beforeScenario: false, afterScenario: true },",
    ]
if not re.search(r"^[ \t]*users:[ \t]*\{", src, re.M):
    rows = [r.split('|') for r in registry.splitlines() if r.strip()]
    additions += [
        pad + "// The users registry: a handle a scenario reads, mapped to a database account of the site (the default",
        pad + "// accounts: cmd-tools-phpmyadmin-cli.sh --add-users). Override one with %s_<HANDLE>_USERNAME and _PASSWORD." % prefix,
        pad + "users: {",
    ]
    for handle, password in rows:
        env = '%s_%s' % (prefix, handle.upper())
        additions.append(pad + "  %s: { username: process.env.%s_USERNAME || '%s', password: process.env.%s_PASSWORD || '%s' }," % (handle, env, handle, env, password))
    additions.append(pad + "},")
    print('  cucumber.js: the users registry (%s)' % ', '.join(r[0] for r in rows))
if additions:
    src = src[:world.end()] + '\n' + '\n'.join(additions) + src[world.end():]

# The address the suite opens when LAUNCH_URL is not set: the placeholder of the scaffold becomes the site's.
placeholder = "process.env.LAUNCH_URL || 'http://localhost:8080'"
if placeholder in src:
    src = src.replace(placeholder, "process.env.LAUNCH_URL || '%s'" % address)
    print('  cucumber.js: the address of the site (%s)' % address)

if src != before:
    open(cucumber_file, 'w').write(src)
PYEOF

  # A first feature, when the project has none for the site yet.
  local feature="${WORKSPACE_SCRIPTS}/plugins/phpmyadmin/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/site.feature" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/site.feature" \
      && echo "  tests/features/site.feature: a first feature for the login, the test databases and the accounts' privileges" ;
  fi

  # The scenarios log in as the default accounts: make sure a site with the test data has them.
  if phpmyadmin_is_installed "${project_path}" ; then
    if ( cd "${project_path}" && phpmyadmin_make_accounts "${user_administrator_password}" > /dev/null 2>&1 ) ; then
      echo "  the default accounts are on the database server (${users[*]})" ;
    else
      echo "  The default accounts could not be made: is the site running (ddev start in ${project_path})?" ;
    fi
  else
    echo "  ${PROJECT_NAME:-the site} has not the test data (built without --install): tests/features/site.feature needs the test databases." ;
  fi
}
