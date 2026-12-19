Feature: The database manager answers, its accounts log in, and each one sees what its privileges allow
  As the owner of the database manager site
  I want the login, the test databases and each default account's privileges to work
  So that a build that came out broken is caught before anything else is tested

  # Placed by the workspace's testing setup as a starting point: it is yours to change.
  # The accounts are the default database accounts (cmd-tools-phpmyadmin-cli.sh --add-users); a scenario logs in by a
  # handle of the users registry in cucumber.js, so no password is written here. It passes on a site built with
  # --install --add-users (the test data of the step pack: the databases webship_shop and webship_library).

  @critical
  Scenario: An account logs in through the form and out again
    Given I am an anonymous user
    When I log in as "editor" with the login form
    Then I should be logged in as "editor"
    When I log out
    Then I should see the login form

  Scenario: A wrong password is refused
    Given I am an anonymous user
    When I log in with the username "viewer" and the password "Not-the-password-1"
    Then the login should be refused with "Access denied for user 'viewer'"

  Scenario: The test databases hold their tables
    Given I am a logged in user with the "viewer" user
    When I open the "webship_shop" database
    Then the database should have the tables "customers, orders, products, stock_by_category"
    When I open the "products" table of the "webship_shop" database
    Then the results should count 30 rows in all

  Scenario Outline: Each default account logs in and sees the shop database
    Given I am a logged in user with the "<account>" user
    Then I should be logged in as "<account>"
    And the navigation panel should list the "webship_shop" database

    Examples:
      | account       |
      | administrator |
      | editor        |
      | viewer        |

  Scenario: Only the administrator sees the library database
    Given I am a logged in user with the "administrator" user
    Then the navigation panel should list the "webship_library" database
    Given I am a logged in user with the "editor" user
    Then the navigation panel should not list the "webship_library" database

  Scenario: An account that may only read is refused a change by the server
    Given I am a logged in user with the "viewer" user
    When I open the "webship_shop" database
    And I will accept the next dialog
    And I run the SQL query "DELETE FROM orders WHERE id = 1"
    Then I should see the error message "DELETE command denied to user 'viewer'"

  Scenario: Only the administrator manages the user accounts
    Given I am a logged in user with the "administrator" user
    Then the user accounts should list "editor"
    And the account "viewer" should have the privileges "SELECT, SHOW VIEW" on the "webship_shop" database
