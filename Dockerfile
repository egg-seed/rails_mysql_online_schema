# syntax=docker/dockerfile:1
# Development Dockerfile with schema migration tools

ARG RUBY_VERSION=3.4
FROM docker.io/library/ruby:$RUBY_VERSION-slim

# Rails app lives here
WORKDIR /app

# Install base packages and schema migration tools
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y \
    curl \
    default-mysql-client \
    libjemalloc2 \
    libvips \
    build-essential \
    default-libmysqlclient-dev \
    git \
    libyaml-dev \
    pkg-config \
    wget \
    lsb-release \
    gnupg2 \
    gpgv && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives

# Install Percona Toolkit (pt-online-schema-change)
RUN wget https://repo.percona.com/apt/percona-release_latest.$(lsb_release -sc)_all.deb && \
    dpkg -i percona-release_latest.$(lsb_release -sc)_all.deb && \
    apt-get update && \
    apt-get install --no-install-recommends -y percona-toolkit && \
    rm percona-release_latest.$(lsb_release -sc)_all.deb && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives

# Install gh-ost
RUN wget https://github.com/github/gh-ost/releases/download/v1.1.7/gh-ost-binary-linux-amd64-20241219160321.tar.gz && \
    tar -xzf gh-ost-binary-linux-amd64-20241219160321.tar.gz && \
    mv gh-ost /usr/local/bin/ && \
    chmod +x /usr/local/bin/gh-ost && \
    rm gh-ost-binary-linux-amd64-20241219160321.tar.gz

# Set development environment
ENV RAILS_ENV="development" \
    BUNDLE_PATH="/usr/local/bundle"

# Install application gems
COPY Gemfile Gemfile.lock ./
RUN bundle install

# Copy application code
COPY . .

# Make sure bin files are executable
RUN chmod +x bin/* && chmod +x bin/docker-entrypoint

# Expose port 3000
EXPOSE 3000

# Entrypoint prepares the database
ENTRYPOINT ["/app/bin/docker-entrypoint"]

# Start the Rails server
CMD ["rails", "server", "-b", "0.0.0.0"]
