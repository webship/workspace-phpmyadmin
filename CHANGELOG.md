# Changelog

## 1.0.0 (2026-12-19)

- First release: the phpMyAdmin builder (`cmd-phpmyadmin-project.sh`, the official release archive 5.2.3 checked against
  its SHA-256, in a DDEV project of type php on the project's own database server, MariaDB or MySQL, with the cookie
  login, the configuration storage, the test data of `@webship-js/phpmyadmin-steps` and the default database
  accounts), the tool for SQL and the site's checks (`cmd-tools-phpmyadmin-cli.sh`), the four user functions the core
  calls, the testing hook that wires the step pack in, and the AI items: the agents `phpmyadmin-site-builder` and
  `phpmyadmin-tester`, the skill `phpmyadmin-scenarios`, the command `/phpmyadmin-test` and two prompts. It suggests the
  `mariadb` and `mysql` plugins and needs neither.
