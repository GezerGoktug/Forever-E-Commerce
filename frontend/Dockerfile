FROM node:22-alpine AS base
RUN npm i -g pnpm@11.28.11

FROM base AS dependencies
WORKDIR /app
COPY . . 
ENV CI="true"
RUN --mount=type=cache,id=pnpm,target=/root/.local/share/pnpm/store pnpm install --frozen-lockfile

FROM dependencies AS builder
WORKDIR /app
COPY --from=dependencies /app ./
RUN pnpm build

FROM nginx:stable-alpine AS runner
COPY --from=builder /app/dist /usr/share/nginx/html
COPY --chmod=644 nginx.conf /etc/nginx/conf.d/default.conf
RUN chmod -R a+rX /usr/share/nginx/html \
 && chown -R nginx:nginx /var/cache/nginx \
 && sed -i -e 's|^pid .*|pid /tmp/nginx.pid;|' -e '/^user /d' /etc/nginx/nginx.conf
USER nginx
EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]