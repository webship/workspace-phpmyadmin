#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, its DDEV project and its host name.')
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help='Configure the site (the cookie login to the project\'s database server, the configuration storage) and load the test data of the step pack: the made-up databases webship_shop and webship_library. Without it the release as it comes, its setup page waiting.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='With --install, make the default database accounts administrator, editor and viewer (their privileges on the test databases, the workspace\'s shared password). What the test scenarios log in as.')
parser.add_argument('-v', '--phpmyadmin-version',
                    default="",
                    help='The release of the official archive, 5.2.3 (the current one) by default. Example: --phpmyadmin-version 5.2.3')
parser.add_argument('-d', '--db-server',
                    default="",
                    help='The database server of the project, as DDEV names it (DDEV\'s default MariaDB when not given). Example: --db-server mysql:8.0')
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the site in a browser when it is ready.')
ARGEOF
