FROM nginx/nginx-unprivileged:stable-alpine3.24

# Temporarily switch to root to update vulnerable Alpine packages
USER root

RUN apk upgrade --no-cache busybox busybox-binsh ssl_client

COPY nginx/default.conf /etc/nginx/conf.d/default.conf
COPY app/ /usr/share/nginx/html/

EXPOSE 8080

# Run as non-root user
USER 101

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD wget -q -O /dev/null http://127.0.0.1:8080/ || exit 1
