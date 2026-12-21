# quaderno server image (for Disco, or any Docker host)
FROM nimlang/nim:2.2.4 AS build
WORKDIR /src
COPY . .
RUN nimble install -y mummy markdown && sh build.sh

FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends git libpcre3 ca-certificates \
 && rm -rf /var/lib/apt/lists/*
COPY --from=build /src/build/quaderno /usr/local/bin/quaderno
COPY start.sh /start.sh
ENV QUADERNO_REPO=/data/wiki PORT=8080
EXPOSE 8080
CMD ["sh", "/start.sh"]
