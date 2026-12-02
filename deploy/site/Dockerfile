FROM nginxinc/nginx-unprivileged:1.30.1-alpine

COPY deploy/site/nginx.conf /etc/nginx/conf.d/default.conf
COPY docs/index.html /usr/share/nginx/html/index.html
COPY docs/privacy/index.html /usr/share/nginx/html/privacy/index.html
COPY docs/media/ /usr/share/nginx/html/media/

EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 CMD wget -qO- http://127.0.0.1:8080/health || exit 1
