FROM golang:1.27-alpine AS build

WORKDIR /src
COPY app/ .
RUN CGO_ENABLED=0 go build -o /server ./cmd/server

FROM alpine:3.23

RUN apk upgrade --no-cache \
    && apk add --no-cache ca-certificates \
    && addgroup -S -g 10001 app \
    && adduser -S -D -H -u 10001 -G app app

COPY --from=build --chown=10001:10001 /server /server

USER 10001:10001
EXPOSE 8080
ENTRYPOINT ["/server"]
