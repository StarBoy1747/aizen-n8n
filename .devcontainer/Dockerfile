FROM docker.n8nio/n8n:latest

USER root
RUN apk add --no-cache bash curl unzip sqlite ca-certificates \
    && curl -sL https://downloads.rclone.org/rclone-current-linux-amd64.zip -o /tmp/rclone.zip \
    && unzip -q /tmp/rclone.zip -d /tmp/rclone_ext \
    && mv /tmp/rclone_ext/rclone-*-linux-amd64/rclone /usr/local/bin/rclone \
    && chmod +x /usr/local/bin/rclone \
    && rm -rf /tmp/rclone.zip /tmp/rclone_ext \
    && mkdir -p /home/node/.n8n /home/node/.config/rclone \
    && chown -R node:node /home/node/.n8n /home/node/.config

USER node