FROM golang:1.25-alpine AS build
WORKDIR /src
COPY backend/go.* ./
RUN go mod download
COPY backend/*.go backend/*.sql ./
COPY KNFinance/seed.json .
RUN CGO_ENABLED=0 go build -o /kn-api .

FROM scratch
WORKDIR /app
COPY --from=build /kn-api .
COPY KNFinance/seed.json .
USER 65534:65534
CMD ["./kn-api"]
