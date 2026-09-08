# Production image for kidzode.com.
#
# This file was dead code until Sep 2026: Coolify built the app with NIXPACKS
# and never read it, so what shipped and what this described had drifted apart
# with nothing to notice. It said `npm run dev`, which would have served
# production traffic from the dev server had anything actually used it.
#
# Now it is the build, and the reason for the switch is SOURCE_COMMIT: a
# nixpacks build has no build arg to carry the commit, so nothing could say what
# production was running. `lwp-deploy stamps` reads /api/health/live.

FROM node:22-alpine AS builder
WORKDIR /app
ENV NEXT_TELEMETRY_DISABLED=1

# npm ci, not npm install: the lockfile is committed, and a build that resolves
# its own versions is a build nobody can reproduce.
COPY package.json package-lock.json ./
RUN npm ci

COPY . .
RUN npm run build

FROM node:22-alpine AS runner
WORKDIR /app

# The commit this image was built from, so a running container can be asked what
# it is serving. Coolify passes SOURCE_COMMIT on every deployment. Baked in
# rather than read at runtime because it is a property of the IMAGE: a runtime
# variable can be edited afterwards and would let the stamp lie. An unset arg
# yields "unknown", which the checker treats as a failure rather than a pass.
ARG SOURCE_COMMIT=unknown
ENV SOURCE_COMMIT=$SOURCE_COMMIT

ENV NODE_ENV=production
ENV NEXT_TELEMETRY_DISABLED=1

RUN addgroup -S nodejs && adduser -S nextjs -G nodejs

COPY --from=builder --chown=nextjs:nodejs /app/.next ./.next
COPY --from=builder --chown=nextjs:nodejs /app/public ./public
COPY --from=builder --chown=nextjs:nodejs /app/node_modules ./node_modules
COPY --from=builder --chown=nextjs:nodejs /app/package.json ./package.json
COPY --from=builder --chown=nextjs:nodejs /app/next.config.ts ./next.config.ts

USER nextjs

# 80, because that is what Coolify already routes to for this app. Changing the
# port means changing ports_exposes in the same breath, and a mismatch there is
# a 502 with everything else looking healthy.
EXPOSE 80
ENV PORT=80
ENV HOSTNAME=0.0.0.0

CMD ["npm", "run", "start"]
