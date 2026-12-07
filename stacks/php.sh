# Plain PHP: lean console application (Symfony Console + PHPUnit + PHPStan)
STACK_TITLE="PHP console (Symfony Console, PHPUnit, PHPStan) – data transformation, import/export"
STACK_DOCROOT=public
STACK_DBS="none sqlite mariadb mysql postgres"
STACK_PHPS="8.6 8.5 8.4"
STACK_SERVICES=""
STACK_NGINX=default
# framework shortcut in ./dc
STACK_DC=console

stack_env() { :; }

stack_install() {
    cp -R "$KIT/templates/php-console/." "$TARGET/"
    ./dc composer install --no-interaction
    ./dc console list
    ./dc test
}

stack_next() {
    echo "New command: create src/Command/…Command.php and register it in bin/console."
    echo "Check:       ./dc composer check   (PHPStan level 8 + PHPUnit)"
}
