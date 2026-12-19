# Stage 1: Build application
FROM node:24.24.0-trixie-slim@sha256:fc3d17e5f2086c620cceb5410af6a7b1e44e6e3079865fbd991101784c896fe6 AS builder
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
FROM gcr.io/distroless/nodejs24-debian13:nonroot@sha256:5fdb66b60fd1637afb585b529db7d4a3c58df77d6deecae93e6fb918844497fe AS runner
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
