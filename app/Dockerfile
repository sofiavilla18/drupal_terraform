FROM drupal:10-apache

# Extensión PHP de Redis + herramientas de compilación temporales
RUN apt-get update \
    && apt-get install -y --no-install-recommends $PHPIZE_DEPS \
    && pecl install redis \
    && docker-php-ext-enable redis \
    && apt-get purge -y --auto-remove $PHPIZE_DEPS \
    && rm -rf /var/lib/apt/lists/* /tmp/pear

# Drush (instalación automatizada del sitio) y módulo Redis de Drupal
WORKDIR /opt/drupal
RUN composer require --no-interaction drush/drush drupal/redis \
    && ln -s /opt/drupal/vendor/bin/drush /usr/local/bin/drush

# Permisos para el directorio de archivos
RUN mkdir -p web/sites/default/files \
    && chown -R www-data:www-data web/sites/default

HEALTHCHECK --interval=30s --timeout=5s --retries=5 \
  CMD curl -fsS http://localhost/ -o /dev/null || exit 1
