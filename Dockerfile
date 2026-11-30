# Stage 1: Build application
FROM node:24.22.3-trixie-slim@sha256:4d00acb4bcc42c454c4eb801526f7ad7f772ea3bd4fd168c5cc2e384abcbb9d4 AS builder
WORKDIR /app

# Copy dependency files for build
COPY package.json package-lock.json ./

# Install all dependencies (skip postinstall: fumadocs-mdx needs content which is not copied yet)
RUN npm ci --ignore-scripts

# Copy source code
COPY . .

# Run fumadocs-mdx (postinstall equivalent - requires content to be present)
RUN npx fumadocs-mdx

# Build the application with standalone output
RUN NODE_OPTIONS="--localstorage-file=/tmp/localstorage" npm run build

# Stage 2: Production runtime
FROM gcr.io/distroless/nodejs24-debian13:nonroot@sha256:675c532423b908f9e56f9d60a4e62309b63cd2a3175acb90a46b96f7ee68e121 AS runner
WORKDIR /app

ENV NODE_ENV=production

# Copy standalone build from builder
COPY --from=builder --chown=65532:65532 /app/.next/standalone ./
COPY --from=builder --chown=65532:65532 /app/.next/static ./.next/static
COPY --from=builder --chown=65532:65532 /app/public ./public

EXPOSE 3000

ENV PORT=3000
ENV HOSTNAME=0.0.0.0

# Start the Next.js server
CMD ["server.js"]
