Feature: The phpMyAdmin plugin on the dashboard
  Once the plugin is activated and installed, the sites folders offer the builder of the database manager, each
  AI folder lists the items of its kind the plugin ships, and the Plugins page lists the plugin
  with its steps.

  # Settings lists every plugin that was added; the package and what the plugin ships are on its own page.
  Scenario: Settings lists the plugin, and its own page names its package and what it ships
    Given I am on "/settings"
     Then I should see "phpMyAdmin"
     When I go to "/settings/plugin/phpmyadmin"
     Then I should see "@webship.co/workspace-phpmyadmin"
      And I should see "cmd-phpmyadmin-project.sh"
      And I should see "phpmyadmin-site-builder"

  Scenario: A sites folder offers the builder of the database manager
    Given I am on "/dev"
     Then "option[value='cmd-phpmyadmin-project.sh']" should be attached

  # The AI folders are searched by name: with every plugin on, a folder lists more than one page of items.
  Scenario: The AI Agents folder lists the agents the plugin ships
    Given I am on "/ai-agents?q=phpmyadmin-"
     Then I should see "phpmyadmin-site-builder"
      And I should see "phpmyadmin-tester"

  Scenario: The AI Skills folder lists the skill the plugin ships
    Given I am on "/ai-skills?q=phpmyadmin-scenarios"
     Then I should see "phpmyadmin-scenarios"

  Scenario: The AI Commands folder lists the command the plugin ships
    Given I am on "/ai-commands?q=phpmyadmin-test"
     Then I should see "phpmyadmin-test"

  Scenario: The AI Prompts folder lists the prompts the plugin ships
    Given I am on "/ai-prompts?q=phpmyadmin-"
     Then I should see "phpmyadmin-build-and-test"
      And I should see "phpmyadmin-scenarios-for-an-area"
