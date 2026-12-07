# CakePHP 5: official skeleton (cakephp/app)
STACK_TITLE="CakePHP 5"
STACK_DOCROOT=webroot
STACK_DBS="mariadb mysql postgres sqlite none"
STACK_PHPS="8.6 8.5 8.4"
STACK_SERVICES=""
STACK_NGINX=default
# framework shortcut in ./dc
STACK_DC=cake

stack_env() { :; }

stack_install() {
    create_project "cakephp/app:^5"
    if [ "$DB_ENGINE" = none ]; then
        # DebugKit's SQL panel opens the default connection (MySQL driver) on every request – HTTP 500 without a database
        cat >> config/bootstrap.php <<'PHP'

// php-docker-dev: no database in this project – DebugKit must not open the default connection
Configure::write('DebugKit.panels', ['DebugKit.SqlLog' => false]);
PHP
    fi
    ./dc cake version
}

stack_next() {
    if [ "$DB_ENGINE" = none ]; then
        echo "No database: the start page reports that it cannot connect – expected. Add one later with ./setup in a new directory."
        echo "Examples:   ./dc cake bake command Hello"
        echo "            ./dc test"
        return
    fi
    echo "The database comes from DATABASE_URL / DATABASE_TEST_URL (docker/php.env) – config/app_local.php reads them."
    echo "Examples:   ./dc cake bake migration CreateArticles title:string created modified"
    echo "            ./dc cake migrations migrate"
    echo "            ./dc cake bake all Articles"
    echo "            ./dc test"
}
