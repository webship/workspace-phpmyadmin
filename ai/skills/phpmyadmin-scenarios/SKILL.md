---
name: phpmyadmin-scenarios
description: Write webship-js scenarios for a site of phpMyAdmin, the web database manager, in the Webship Workspace from phrases that exist — the step pack's steps by area (the cookie login and its refusal, databases, tables and tabs as an account's privileges allow, a table's structure, the result grid with sorting, pages, the quick filter and the search form, the SQL box and the server's refusals, inserting, editing and deleting rows with their confirmation, export and import, the user accounts and their privileges), the handles of the users registry, the traps found on a real site, and three features that pass on a site built with the test databases and the default accounts. Use when writing or fixing a scenario for a database manager site, choosing a step for a page, or turning a manual check of an account's privileges into a feature.
---

# phpmyadmin-scenarios

Scenarios for a site built with the phpMyAdmin plugin (`bash cmd-phpmyadmin-project.sh <site> --install
--add-users`, the official release with the test databases of the step pack) in a container-based workspace (DDEV by
default), tested with webship-js and `@webship-js/phpmyadmin-steps` once `bash cmd-tools-testing.sh <site>` set the
project up. Every phrase below exists in the pack or in webship-js; a scenario names neither the manager nor the
database server.

## The accounts

Log in by a handle of the users registry in `cucumber.js`: `administrator` (every privilege, with GRANT OPTION),
`editor` (every privilege on `webship_shop`) and `viewer` (SELECT and SHOW VIEW on `webship_shop`). They are
database accounts. Never write a password; never create or delete an account, or change a password, in a suite.

## The session

```gherkin
Given I am a logged in user with the "editor" user
Given I am an anonymous user
When I log in as "viewer" with the login form
When I log in with the username "viewer" and the password "Not-the-password-1"
Then the login should be refused with "Access denied for user 'viewer'"
Then I should be logged in as "editor"
Then I should not be logged in
Then I should see the login form
When I log out
When I choose the language "Deutsch - German"
Then the login form should be headed "Anmeldung"
```

## Databases, tables and tabs

```gherkin
When I go to the server start page
When I open the "webship_shop" database
When I open the "products" table of the "webship_shop" database
When I open the "SQL" tab
Then I should see the "User accounts" tab
Then I should not see the "User accounts" tab
Then the "Browse" tab should be the current one
Then the breadcrumb should name the table "products"
Then the navigation panel should list the "webship_shop" database
Then the navigation panel should not list the "webship_library" database
Then the databases page should list "webship_shop"
Then the database should have the tables "customers, orders, products, stock_by_category"
Then the database should not have the table "webship_test_import"
Then the table "products" should hold 30 rows
Then the table should have the columns "id, customer_id, product_id, quantity, ordered_at"
Then the "ordered_at" column should be of the type "date"
Then the table should have the index "PRIMARY"
```

## Browsing rows

```gherkin
Then the results should count 30 rows in all
Then the results page should show 25 rows
Then the results should have the columns "id, sku, name, category, price, stock"
Then the results should have a row with "Iron Pan"
Then the "price" of the row with "Iron Pan" should be "10.50"
When I sort the results by "price"
Then the results should be sorted by "price" ascending
When I go to the next page of results
When I filter the rows of the page with "Kite"
Then the page should show 2 rows
When I search the table for "Toys" in "category"
```

## Running SQL and the messages

```gherkin
When I run the SQL query "SELECT name, city FROM customers WHERE city = 'Oslo'"
When I run the SQL query:
  """
  SELECT category, products FROM stock_by_category
  """
Then I should see the success message "1 row inserted."
Then I should see the error message "#1142 - INSERT command denied to user 'viewer'"
Then I should see no error message
```

## Rows

```gherkin
When I insert a row into the "customers" table of the "webship_shop" database with:
  | column | value                 |
  | name   | Webship test customer |
When I browse the table again
When I edit the row with "Webship test customer" with:
  | column | value  |
  | city   | Bergen |
When I start to delete the row with "Webship test customer"
Then the confirmation should ask "DELETE FROM customers"
When I cancel
When I delete the row with "Webship test customer"
```

## Export and import

```gherkin
When I export the "customers" table of the "webship_shop" database as "CSV"
When I export the "webship_library" database as "SQL"
Then the exported file should be named "customers.csv"
Then the exported file should contain "The Lantern Road"
When I import the file "tests/fixtures/import.sql" into the "webship_shop" database
When I drop the "webship_test_import" table
```

## User accounts

```gherkin
Then the user accounts should list "editor"
Then the account "viewer" should have the global privileges "USAGE"
Then the account "viewer" should have the privileges "SELECT, SHOW VIEW" on the "webship_shop" database
When I try to change my password to "New-pass-1" retyped as "New-pass-2"
Then the password change should be refused with "The passwords aren't the same!"
```

## Traps found on a real site

- The tabs follow the privileges, the rest is refused by the server: the viewer is offered "Insert" and "Edit", and
  the server answers "#1142 - INSERT command denied". Test the refusal, not the absence of the button.
- A query of the SQL box that changes or removes data (DELETE, DROP, TRUNCATE) asks first in the browser's own
  dialog: write `Given I will accept the next dialog` (webship-js) before `When I run the SQL query "…"`.
- Some messages are notices at the top that fade after a few seconds ("The row has been deleted."); the success
  message step watches for them as they show, so put it right after the action.
- A sort chosen in the grid is kept for the account between visits unless the site turns that off (the plugin's builds
  do, `RememberSorting`); on another site, sort twice or read a sort the scenario chose itself.
- The "Search this table" box hides rows of the page only; the "Search" tab asks the server.
- The import step reads the file from the project folder: copy `tests/fixtures/import.sql` from the pack.
- What a scenario makes, it removes in the same scenario: a stopped run otherwise leaves a row or a table that
  changes the rows and checksums of `--counts` (`cmd-tools-phpmyadmin-cli.sh <site> --tidy` removes it).

## Examples

Three features that pass on a site built with `--install --add-users`: `examples/session.feature`,
`examples/rows.feature` and `examples/accounts.feature`.

Copy them into `tests/features/` of the project and run them:

```bash
bash cmd-tools-testing.sh <site> --run --path tests/features/session.feature
```

## The book

For any automated functional testing in this work (a Gherkin feature, a step definition, choosing a
step, a test run and its failures), read the book *Automated Functional Testing Recipes* first.

- **Where.** Use the first that exists: `.claude/automated-functional-testing-recipes/` in the project,
  `~/.claude/automated-functional-testing-recipes/` (installed by webship/webship-js-ai-agent,
  webship/webship-js-skills or webship/ai-agents), or
  https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes
- **How.** Its `README.md` first, then the chapter that matches the task (one file per chapter,
  named by its subject), not the single complete file.
- **Which wins.** The installed webship-js package and the step pack are the source of truth for
  step phrasing. When they differ from the book, follow them and say so.
- **For a database manager.** Start with `ch10-authentication-authorization.md` (logins, refusals and what each
  account may do), `ch06-form-testing-recipes.md` (the fields, errors and buttons of a form) and
  `ch07-waiting-dynamic-content.md` (waiting on the site's own signals, never on the clock).
