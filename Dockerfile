ARG PHP_VERSION=8.3

FROM php:${PHP_VERSION}-apache

ENV APACHE_DOCUMENT_ROOT /var/www/html

RUN sed -ri -e 's!/var/www/html!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/sites-available/*.conf

# mod_headers: .htaccess files can set HTTP headers (e.g. X-Content-Type-Options and Content-Security-Policy for uploaded
# files in public/uploads of the Vaííčko framework). Without it, "<IfModule mod_headers.c>" blocks are silently skipped.
RUN a2enmod headers

RUN apt-get update

# Install xdebug. The images of PHP 8.6+ do not contain pecl any more, there Xdebug is built from its source code
# (XDEBUG_VERSION: the first version supporting PHP 8.6; an alpha, change it when a stable version is released).
ARG XDEBUG_VERSION=3.6.0alpha1
RUN if command -v pecl > /dev/null; then pecl install xdebug; \
    else curl -fsSL "https://github.com/xdebug/xdebug/archive/refs/tags/${XDEBUG_VERSION}.tar.gz" -o /tmp/xdebug.tar.gz \
        && mkdir /tmp/xdebug && tar -xzf /tmp/xdebug.tar.gz -C /tmp/xdebug --strip-components=1 \
        && cd /tmp/xdebug && phpize && ./configure && make -j"$(nproc)" && make install \
        && cd / && rm -rf /tmp/xdebug /tmp/xdebug.tar.gz; \
    fi \
    && docker-php-ext-enable xdebug \
    && echo "xdebug.mode=debug" >> /usr/local/etc/php/conf.d/docker-php-ext-xdebug.ini \
    && echo "xdebug.start_with_request=yes" >> /usr/local/etc/php/conf.d/docker-php-ext-xdebug.ini \
    && echo "xdebug.client_port=9003" >> /usr/local/etc/php/conf.d/docker-php-ext-xdebug.ini \
    && echo "xdebug.client_host=host.docker.internal" >> /usr/local/etc/php/conf.d/docker-php-ext-xdebug.ini


RUN apt-get install -y libicu-dev libpng-dev libonig-dev

# mbstring (required by the Vaííčko framework) is built into the images up to PHP 8.5, the images of PHP 8.6+ lack it
RUN php -m | grep -qix mbstring || docker-php-ext-install mbstring

RUN docker-php-ext-configure intl \
    && docker-php-ext-install intl

RUN docker-php-ext-install pdo_mysql

RUN docker-php-ext-install gd
