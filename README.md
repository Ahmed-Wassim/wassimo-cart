# Wassimo Cart

Cart API for creating and managing each user's cart. It uses the Catalog service for current item availability and pricing.

**Stack:** Go · chi · pgx · PostgreSQL · SQLC · Goose

## How It Works

```mermaid
flowchart LR
    C[Client] --> G[Gateway: JWT verification]
    G -->|Trusted X-User-Id| H[Cart HTTP handlers]
    H --> S[Cart store]
    S -->|Availability and price| K[Catalog service]
    S -->|Cart data| D[(PostgreSQL)]
```

## Quick Start

Copy the example config. Compose uses the external `wassimo-network` shared with Catalog; create it once if it does not exist:

```bash
cp .env.example .env
docker network create wassimo-network
```

### Local

Start the Catalog service at the configured local URL, then:

```bash
docker compose up -d cart-db
make migrate
go run ./cmd/api
```

`make migrate` requires Goose to be installed on the host. The example config expects PostgreSQL at `localhost:5442` and Catalog at `localhost:9050`.

### Docker Compose

```bash
docker compose up -d cart-db
make migrate
docker compose up --build cart
```

Catalog must be attached to the network and reachable as `catalog`. The development API is available at `http://localhost:9052`.

### Verify

```bash
curl http://localhost:9052/health
curl http://localhost:9052/ready
```

## Configuration

| Variable | Required | Default | Description |
|---|---|---|---|
| `PORT` | No | `8080` | HTTP listen port |
| `ENV` | No | — | Set to `prod` to skip loading `.env` |
| `DATABASE_URL` | Yes | — | PostgreSQL connection URL |
| `CATALOG_SERVICE_URL` | Yes | — | Catalog service base URL |
| `POSTGRES_DB` | Compose | — | Database created by the Postgres container |
| `POSTGRES_USER` | Compose | — | Database user |
| `POSTGRES_PASSWORD` | Compose | — | Local development password; replace outside local development |

Compose overrides the database and Catalog URLs inside the API container to use Docker service names.

## Routes Overview

| Method | Path | Purpose |
|---|---|---|
| `GET` | `/health` | Process health |
| `GET` | `/ready` | PostgreSQL readiness |
| `GET` | `/cart/` | Get the authenticated user's cart |
| `POST` | `/cart/items` | Add an item |
| `PATCH` | `/cart/items/{id}` | Set quantity; zero removes the item |
| `DELETE` | `/cart/` | Clear the cart |

Cart routes require `X-User-Id`, injected by the trusted Gateway. This service does not authenticate that header itself; do not expose it directly to untrusted clients.

## Key Behavior

- Each user has one cart, and all items in it must belong to the same branch.
- Adding an item checks current Catalog availability and price, then atomically creates the cart if needed and updates its item.
- Setting a positive quantity refreshes the item's Catalog data. Setting quantity to zero removes it.
- Cart reads use saved item snapshots and do not call Catalog.
- `/health` checks the process; `/ready` checks PostgreSQL.

## Development

- `make gen` regenerates database code from [`db/queries`](db/queries) and [`db/schema`](db/schema).
- `make build` builds all Go packages.
- `make vet` runs `go vet`.
