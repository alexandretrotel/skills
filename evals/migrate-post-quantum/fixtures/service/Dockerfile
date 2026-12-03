FROM golang:1.22-bookworm AS build
WORKDIR /src
COPY . .
RUN go build -o /api ./cmd/api
FROM debian:bookworm-slim
COPY --from=build /api /api
CMD ["/api"]
