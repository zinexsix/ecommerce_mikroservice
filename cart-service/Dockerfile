# Tahap 1: compile program Go
FROM golang:1.24-alpine AS build
WORKDIR /src
COPY go.mod go.sum* ./
COPY *.go ./
# go mod tidy mengunduh dependency dan melengkapi go.sum kalau belum ada
RUN go mod tidy && CGO_ENABLED=0 go build -ldflags="-s -w" -o /cart-service .
# Tahap 2: image akhir hanya berisi binary hasil compile (ukurannya belasan MB)
FROM alpine:3.20
RUN adduser -D app
COPY --from=build /cart-service /usr/local/bin/cart-service
USER app
EXPOSE 8081
CMD ["cart-service"]
