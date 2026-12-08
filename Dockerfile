ARG WODBY_BASE_IMAGE
FROM ${WODBY_BASE_IMAGE} AS build

# Node.js builds the frontend assets only; the final image doesn't have it.
USER root
RUN apk add --no-cache nodejs npm
USER wodby

ARG COPY_FROM
COPY --chown=wodby:wodby ${COPY_FROM} /usr/src/app

# Vite writes the assets to public/build. Views and migrations are compiled into the binary.
RUN set -e; \
    if [ ! -f go.mod ]; then echo 'go.mod is missing: build the repository root of a Laravel Go application' >&2; exit 1; fi; \
    if [ -f package.json ]; then \
      if [ -f package-lock.json ]; then npm ci; else npm install; fi; \
      npm run build; \
    fi; \
    CGO_ENABLED=0 go build -trimpath -ldflags='-s -w' -o /tmp/app .; \
    mkdir -p public storage

FROM ${WODBY_BASE_IMAGE}

# The binary runs from /usr/src/app, next to the directories it reads at runtime.
COPY --from=build /tmp/app /home/wodby/go/bin/app
COPY --from=build --chown=wodby:wodby /usr/src/app/public /usr/src/app/public
COPY --from=build --chown=wodby:wodby /usr/src/app/storage /usr/src/app/storage

CMD ["app"]
