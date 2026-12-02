FROM node:18.19-slim AS assets
WORKDIR /app
COPY package.json pnpm-lock.yaml ./
RUN corepack enable && pnpm install --frozen-lockfile
COPY . .
RUN pnpm build

FROM ruby:3.2.2-slim
WORKDIR /app
RUN apt-get update && apt-get install -y --no-install-recommends build-essential libpq-dev && rm -rf /var/lib/apt/lists/*
COPY Gemfile Gemfile.lock ./
RUN bundle install --without development test
COPY . .
COPY --from=assets /app/public/vite /app/public/vite
CMD ["bundle", "exec", "puma", "-C", "config/puma.rb"]
