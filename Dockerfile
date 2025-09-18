# Dockerfile para NestJS con pnpm (multi-stage)

# Etapa de build (todas las dependencias, incluidas dev)
FROM node:20-alpine AS builder
WORKDIR /app

# Dependencias del sistema (opcional pero útil)
RUN apk add --no-cache libc6-compat openssl

# Habilitar pnpm via corepack y preparar dependencias
ENV PNPM_HOME="/root/.local/share/pnpm"
ENV PATH="$PNPM_HOME:$PATH"
RUN corepack enable

# Copiar sólo archivos de dependencias para aprovechar la caché
COPY package.json pnpm-lock.yaml ./
RUN pnpm install --frozen-lockfile

# Copiar el resto del código y compilar
COPY . .
RUN pnpm build

# Etapa de runtime (solo dependencias de prod)
FROM node:20-alpine AS runner
WORKDIR /app
ENV NODE_ENV=production

# Habilitar pnpm via corepack en runtime
ENV PNPM_HOME="/root/.local/share/pnpm"
ENV PATH="$PNPM_HOME:$PATH"
RUN corepack enable

# Instalar sólo dependencias de producción
COPY package.json pnpm-lock.yaml ./
RUN pnpm install --prod --frozen-lockfile

# Copiar artefactos compilados desde builder
COPY --from=builder /app/dist ./dist

# Puerto (alinea con src/main.ts que usa 3002 por defecto)
EXPOSE 3002

# Comando de arranque en producción
CMD ["node", "dist/main.js"]
