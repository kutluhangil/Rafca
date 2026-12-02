# syntax=docker/dockerfile:1

FROM golang:1.27-alpine AS builder
WORKDIR /src

COPY services/match/go.mod services/match/go.sum ./services/match/
WORKDIR /src/services/match
RUN go mod download

COPY services/match/ ./
RUN CGO_ENABLED=0 GOOS=linux go build -trimpath -ldflags="-s -w" -o /out/matchd ./cmd/matchd

FROM gcr.io/distroless/static-debian12:nonroot
COPY --from=builder /out/matchd /matchd
COPY data/publishers.txt /etc/rafca/publishers.txt

ENV MATCH_ADDR=:8080
ENV PUBLISHERS_PATH=/etc/rafca/publishers.txt

EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 CMD ["/matchd", "-healthcheck"]
ENTRYPOINT ["/matchd"]
