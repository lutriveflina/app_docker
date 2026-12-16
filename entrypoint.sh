#!/bin/bash
set -e

# Configure SSH public key if provided
if [ -n "${SSH_PUBLIC_KEY:-}" ]; then
    echo "$SSH_PUBLIC_KEY" > /home/deploy/.ssh/authorized_keys
    chmod 600 /home/deploy/.ssh/authorized_keys
    chown deploy:deploy /home/deploy/.ssh/authorized_keys

    echo "$SSH_PUBLIC_KEY" > /root/.ssh/authorized_keys
    chmod 600 /root/.ssh/authorized_keys
    chown root:root /root/.ssh/authorized_keys
fi

# Configure fallback password for initial testing if provided
if [ -n "${SSH_PASSWORD:-}" ]; then
    echo "deploy:${SSH_PASSWORD}" | chpasswd
    echo "root:${SSH_PASSWORD}" | chpasswd
fi

# Lock SSH to key-only authentication when SSH_DISABLE_PASSWORD=true
if [ "${SSH_DISABLE_PASSWORD:-false}" = "true" ]; then
    sed -i 's/^#*PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config
else
    sed -i 's/^#*PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config
fi

# Ensure /var/www/html ownership and CodeIgniter 4 writable directory
chown -R deploy:www-data /var/www/html
if [ -d /var/www/html/writable ]; then
    chmod -R 775 /var/www/html/writable
fi

mkdir -p /run/sshd /var/run/sshd

exec "$@"