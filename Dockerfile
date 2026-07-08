FROM ruby:3.3-slim

WORKDIR /gem

RUN apt-get update && apt-get install -y \
  build-essential \
  git \
  libyaml-dev \
  libssl-dev \
  zlib1g-dev \
  nodejs \
  && rm -rf /var/lib/apt/lists/*

COPY Gemfile Gemfile.lock importmap-sentinel.gemspec ./
COPY lib/importmap/sentinel/version.rb lib/importmap/sentinel/version.rb

RUN bundle install

COPY . .
