# Base image
FROM node:20-bookworm-slim

# Copy repository
COPY . /metrics
WORKDIR /metrics

# Environment variables
# Must be set before installing node modules so puppeteer skips its bundled chromium download
# (the container uses google-chrome-stable instead, see PUPPETEER_BROWSER_PATH)
ENV PUPPETEER_SKIP_DOWNLOAD=true
ENV PUPPETEER_SKIP_CHROMIUM_DOWNLOAD=true
ENV PUPPETEER_BROWSER_PATH=google-chrome-stable

# System dependencies
# Fonts are required to support major charsets when rendering output
RUN chmod +x /metrics/source/app/action/index.mjs \
  && apt-get update \
  && apt-get install -y --no-install-recommends \
    ca-certificates curl gnupg unzip \
    fonts-ipafont-gothic fonts-wqy-zenhei fonts-thai-tlwg fonts-kacst fonts-freefont-ttf \
    libxss1 libx11-xcb1 libxtst6 lsb-release \
  && rm -rf /var/lib/apt/lists/*

# Google chrome
# Based on https://github.com/GoogleChrome/puppeteer/blob/master/docs/troubleshooting.md#running-puppeteer-in-docker
# Uses the signed-by keyring instead of the deprecated "apt-key add" command
RUN install -m 0755 -d /etc/apt/keyrings \
  && curl -fsSL https://dl.google.com/linux/linux_signing_key.pub -o /etc/apt/keyrings/google-chrome.asc \
  && chmod a+r /etc/apt/keyrings/google-chrome.asc \
  && echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/google-chrome.asc] https://dl.google.com/linux/chrome/deb/ stable main" > /etc/apt/sources.list.d/google-chrome.list \
  && apt-get update \
  && apt-get install -y --no-install-recommends google-chrome-stable \
  && rm -rf /var/lib/apt/lists/*

# Deno (miscellaneous scripts)
RUN curl -fsSL https://deno.land/install.sh | DENO_INSTALL=/usr/local sh

# Ruby (to support github licensed gem) and python (for node-gyp)
RUN apt-get update \
  && apt-get install -y --no-install-recommends ruby-full git g++ cmake pkg-config libssl-dev python3 \
  && gem install licensed \
  && rm -rf /var/lib/apt/lists/*

# Install node modules and rebuild indexes
RUN npm ci \
  && npm run build

# Execute GitHub action
ENTRYPOINT ["node", "/metrics/source/app/action/index.mjs"]
