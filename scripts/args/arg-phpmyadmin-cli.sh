#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The database manager site in this workspace.')
parser.add_argument('-q', '--query',
                    default="_none_",
                    help='Run SQL on the site\'s database server as its root account, in the web container (the statement goes in a file, not on a command line). Example: --query "SELECT COUNT(*) FROM webship_shop.products"')
parser.add_argument('--data',
                    action='store_true',
                    default=False,
                    help='Load the test data again: the databases webship_shop and webship_library are made anew.')
parser.add_argument('--logs',
                    action='store_true',
                    default=False,
                    help='Show the end of the web container\'s log.')
parser.add_argument('--counts',
                    action='store_true',
                    default=False,
                    help='Say what the test databases hold (the accounts, tables, rows and the checksum of each table), to compare test runs.')
parser.add_argument('--tidy',
                    action='store_true',
                    default=False,
                    help='Remove what a stopped test run left behind (the webship_test_* tables, the rows named "Webship test ...").')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='Make the default database accounts administrator, editor and viewer again (their passwords and privileges back).')
parser.add_argument('-x', '--cancel-users',
                    action='store_true',
                    default=False,
                    help='Remove the default database accounts from the server.')
ARGEOF
