FROM php:8.3-apache

RUN docker-php-ext-install pdo pdo_mysql

COPY --chown=www-data:www-data php/www/ /var/www/html/

RUN chown -R www-data:www-data /var/www/html/uploads \
    && chmod -R 777 /var/www/html/uploads
