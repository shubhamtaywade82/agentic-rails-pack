FROM ruby:3.4-slim
RUN apt-get update -qq && apt-get install -y -qq git build-essential --no-install-recommends && rm -rf /var/lib/apt/lists/*
WORKDIR /app
RUN gem install minitest --no-document
