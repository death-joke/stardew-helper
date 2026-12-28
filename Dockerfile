# syntax=docker/dockerfile:1

# --- Étape 1 : construction de l'application ---------------------------------------------------
# --platform=$BUILDPLATFORM : l'app est construite une seule fois, sans émulation ; seule l'étape nginx dépend de l'architecture.
FROM --platform=$BUILDPLATFORM node:24-alpine AS build
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
RUN npm run build

# --- Étape 2 : image finale, uniquement nginx + fichiers statiques ------------------------------
FROM nginx:1.30-alpine-slim AS runtime
# Applique les correctifs Alpine pas encore repris par l'image nginx officielle.
# Ce RUN s'exécute sur l'architecture cible : la CI a besoin de QEMU pour arm64.
RUN apk upgrade --no-cache
COPY deploy/nginx.conf /etc/nginx/conf.d/default.conf
COPY deploy/security-headers.conf /etc/nginx/snippets/security-headers.conf
COPY --from=build /app/dist /usr/share/nginx/html
EXPOSE 80
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s CMD wget -q -O /dev/null http://127.0.0.1/ || exit 1
