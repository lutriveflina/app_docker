FROM php:8.3-fpm

# Install system dependencies, Nginx, OpenSSH, Supervisor, and PHP build libs
RUN apt-get update && apt-get install -y --no-install-recommends \
    nginx \
    openssh-server \
    supervisor \
    git \
    unzip \
    curl \
    libpng-dev \
    libjpeg62-turbo-dev \
    nano \
    default-mysql-client \
    libfreetype6-dev \
    libonig-dev \
    libxml2-dev \
    libzip-dev \
    libicu-dev \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j$(nproc) \
    mysqli \
    pdo_mysql \
    mbstring \
    exif \
    pcntl \
    bcmath \
    gd \
    intl \
    zip \
    xml \
    opcache \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Install Composer
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

# Create non-root deploy user (UID/GID 1000) and align with www-data
RUN groupadd -g 1000 deploy \
    && useradd -u 1000 -g deploy -G www-data -m -s /bin/bash deploy \
    && mkdir -p /var/run/sshd /var/log/supervisor /home/deploy/.ssh /root/.ssh \
    && chmod 700 /home/deploy/.ssh /root/.ssh \
    && chown -R deploy:deploy /home/deploy/.ssh

# SSH configuration
RUN sed -i 's/^#*PermitRootLogin.*/PermitRootLogin yes/' /etc/ssh/sshd_config \
    && sed -i 's/^#*PubkeyAuthentication.*/PubkeyAuthentication yes/' /etc/ssh/sshd_config \
    && sed -i 's/^#*ChallengeResponseAuthentication.*/ChallengeResponseAuthentication no/' /etc/ssh/sshd_config \
    && sed -i 's/^#*UsePAM.*/UsePAM yes/' /etc/ssh/sshd_config

# Copy configurations
COPY php/opcache.ini /usr/local/etc/php/conf.d/opcache.ini
COPY nginx/default.conf /etc/nginx/sites-available/default
COPY supervisord.conf /etc/supervisor/conf.d/supervisord.conf
COPY entrypoint.sh /usr/local/bin/entrypoint.sh

RUN chmod +x /usr/local/bin/entrypoint.sh \
    && chown -R deploy:www-data /var/www/html

WORKDIR /var/www/html

EXPOSE 80 22

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["/usr/bin/supervisord", "-c", "/etc/supervisor/conf.d/supervisord.conf"]

# Install system dependencies (termasuk git & unzip untuk pull/composer di dalam container)
RUN apt-get update && apt-get install -y \
    git \
    curl \
    unzip \
    zip \
    libpng-dev \
    libonig-dev \
    libxml2-dev \
    libzip-dev \
    libicu-dev \
    libfreetype6-dev \
    libjpeg62-turbo-dev \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j$(nproc) \
    pdo_mysql \
    mbstring \
    exif \
    pcntl \
    bcmath \
    gd \
    zip \
    intl \
    xml \
    opcache \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# Install Composer
COPY --from=composer:latest /usr/bin/composer /usr/bin/composer

WORKDIR /var/www/html

# Set permissions for www-data
RUN chown -R www-data:www-data /var/www/html

EXPOSE 9000
CMD ["php-fpm"]
