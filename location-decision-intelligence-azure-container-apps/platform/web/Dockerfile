FROM node:24-bookworm-slim AS build
WORKDIR /source
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
RUN npm run build

FROM node:24-bookworm-slim
WORKDIR /app
ENV HOSTNAME=0.0.0.0 PORT=3000
COPY --chown=node:node --from=build /source/.next/standalone ./
COPY --chown=node:node --from=build /source/.next/static ./.next/static
USER node
EXPOSE 3000
CMD ["node", "server.js"]
