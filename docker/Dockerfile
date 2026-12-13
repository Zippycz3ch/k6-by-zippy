ARG K6_RELEASE=2.4.0
FROM golang:1.27.5-alpine AS builder
ARG K6_RELEASE

RUN apk add --no-cache git

WORKDIR /k6-build

ENV GOTOOLCHAIN=auto

RUN go install go.k6.io/xk6/cmd/xk6@v1.5.1

# The tagged InfluxDB extension still targets k6 v1; this upstream revision supports v2.
RUN /go/bin/xk6 build "v${K6_RELEASE}" --output /k6-build/k6 \
    --with github.com/grafana/xk6-output-influxdb@v0.7.1-0.20261111060511-9e5eeaa74842 \
    --with github.com/grafana/xk6-faker@v0.5.5


FROM grafana/k6:${K6_RELEASE}-with-browser

COPY --from=builder /k6-build/k6 /usr/bin/k6

USER root
RUN apk update && apk upgrade && apk add bash && apk add jq && apk add curl

ENV K6_OUT=xk6-influxdb=http://influxdb:8086 \
    K6_INFLUXDB_ORGANIZATION=k6org \
    K6_INFLUXDB_BUCKET=k6 \
    K6_INFLUXDB_INSECURE=true \
    K6_INFLUXDB_PUSH_INTERVAL=1s \
    K6_INFLUXDB_CONCURRENT_WRITES=10000 \
    K6_INFLUXDB_PRECISION=250ms \
    K6_SYSTEM_TAGS="proto,subproto,status,method,url,name,group,check,error,error_code,tls_version,scenario,service,expected_response,vu,iter"


WORKDIR /tests

ENTRYPOINT ["k6"]
