# sportello server image (for Disco, or any Docker host). Build context: sportello/src
#   docker build -f poc/Dockerfile .
FROM nimlang/nim:2.2.4 AS build
RUN apt-get update && apt-get install -y --no-install-recommends libpcre3 git && rm -rf /var/lib/apt/lists/*
WORKDIR /src
COPY . .
RUN sh deps.sh && nimble install -y mummy && sh poc/build.sh

FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates && rm -rf /var/lib/apt/lists/*
COPY --from=build /src/poc/build/sportello /usr/local/bin/sportello
COPY --from=build /src/poc/seed /seed
ENV SPORTELLO_DATA=/data SPORTELLO_SEED=/seed PORT=8080
EXPOSE 8080
CMD ["sportello"]
