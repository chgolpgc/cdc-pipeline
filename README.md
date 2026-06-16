# CDC Pipeline — Local Development

A local Change Data Capture (CDC) pipeline built as a senior data engineering learning project. Captures row-level changes from PostgreSQL in real time and streams them downstream via Kafka into a Delta Lake lakehouse — all running on a single machine with Docker Compose.

> **Status:** In progress 

---

## What this project covers

- Log-based CDC using Debezium (WAL / pgoutput)
- Event streaming with Apache Kafka + Schema Registry
- Stream processing with Apache Spark Structured Streaming
- Bronze / Silver medallion lakehouse using Delta Lake
- Fully local, no cloud required
- ARM64 native (Apple Silicon compatible)

---

## Architecture

```
PostgreSQL (source)
     │  WAL / pgoutput replication slot
     ▼
Debezium Connector (Kafka Connect)
     │  Avro-encoded CDC events
     ▼
Apache Kafka + Schema Registry
     │  Kafka Consumer (Spark Structured Streaming)
     ▼
Spark Structured Streaming
     │
     ├── Delta Lake Bronze  (raw CDC events)
     └── Delta Lake Silver  (merged current state)
```

---

## Prerequisites

| Requirement | Version | Notes |
|---|---|---|
| Docker Desktop | Latest | Enable Rosetta for Apple Silicon |
| Python | 3.11+ | For seeder and Spark job |
| Java | 11 or 17 | Required by Spark |
| uv | Latest | Python package manager |
| Git | Any | |

### Docker Desktop settings (Apple Silicon)

- Settings → Resources → Memory: **12 GB minimum**
- Settings → Resources → CPUs: **4 minimum**
- Settings → General → ✅ Use Rosetta for x86/amd64 emulation

---

## Project structure

```
cdc-pipeline/
├── docker-compose.yml       # All services
├── .env                     # Local secrets (git-ignored)
├── .env.example             # Template — copy to .env and fill in
├── .gitignore
├── sql/                     # DDL files, auto-run on first Postgres start
│   ├── 01_customers.sql
│   ├── 02_products.sql
│   └── 03_orders.sql
└── seeder/                  # Synthetic data generator
    ├── seed.py
    └── requirements.txt
```

---

## Environment variables

Copy `.env.example` to `.env` and fill in your values:

```bash
cp .env.example .env
```

```env
POSTGRES_USER=
POSTGRES_PASSWORD=
POSTGRES_DB=
POSTGRES_PORT=
```

---

## Getting started

### 1. Clone the repo

```bash
git clone <repo-url>
cd cdc-pipeline
cp .env.example .env   # then fill in your values
```

### 2. Start PostgreSQL

```bash
docker compose up -d postgres
```

Wait ~10 seconds, then verify the container is healthy:

```bash
docker compose ps
```

### 3. Verify WAL is enabled

This is required for CDC — confirm the output is `logical`:

```bash
docker exec cdc_postgres psql -U cdcuser -d cdcdb -c "SHOW wal_level;"
```

### 4. Verify tables were created

The SQL files in `sql/` run automatically on first start:

```bash
docker exec cdc_postgres psql -U cdcuser -d cdcdb -c "\dt"
```

Expected output:

```
 Schema |   Name    | Type  |  Owner
--------+-----------+-------+---------
 public | customers | table | cdcuser
 public | orders    | table | cdcuser
 public | products  | table | cdcuser
```

> **Note:** The init scripts only run on a fresh data directory. If you already had a `./volumes/postgres` from a previous run, wipe it first: `rm -rf ./volumes/postgres` then restart.

### 5. Seed synthetic data

```bash
cd seeder
pip install -r requirements.txt
python seed.py
```

Verify:

```bash
docker exec cdc_postgres psql -U cdcuser -d cdcdb \
  -c "SELECT COUNT(*) FROM customers; SELECT COUNT(*) FROM products; SELECT COUNT(*) FROM orders;"
```

Expected: 50 customers, 20 products, 100 orders.

---

## Demo schema

The pipeline uses a synthetic e-commerce domain with three related tables:

- **customers** — inserts on signup, updates on profile changes
- **products** — low-volume price and stock updates
- **orders** — high-volume; full lifecycle from PENDING → CONFIRMED → SHIPPED → DELIVERED

This domain naturally produces all three CDC operation types: INSERT, UPDATE, and DELETE.

---

## Useful commands

```bash
# Start Postgres
docker compose up -d postgres

# Stop all services (data preserved)
docker compose down

# Wipe Postgres data and start fresh
docker compose down && rm -rf ./volumes/postgres && docker compose up -d postgres

# Open a psql shell
docker exec -it cdc_postgres psql -U cdcuser -d cdcdb

# View Postgres logs
docker compose logs postgres

# Check WAL and replication settings
docker exec cdc_postgres psql -U cdcuser -d cdcdb \
  -c "SHOW wal_level; SHOW max_replication_slots; SHOW max_wal_senders;"

# Read a file from inside the container
docker exec cdc_postgres ls /docker-entrypoint-initdb.d/
```

---

## Port allocation

| Service | Port | Access |
|---|---|---|
| PostgreSQL | 5432 | `localhost:5432` — connect via DBeaver, pgAdmin, or psql |

More services will be added in subsequent phases.

---

## Phases

- [ ] **Phase 1** — PostgreSQL with WAL enabled, schema, synthetic data seeder
- [ ] **Phase 2** — Kafka + Schema Registry + Debezium CDC connector
- [ ] **Phase 3** — Spark Structured Streaming → Delta Lake Bronze
- [ ] **Phase 4** — Silver layer MERGE (upsert + soft deletes)
- [ ] **Phase 5** — Observability (Kafka UI, structured logging, quality checks)
- [ ] **Phase 6** — Testing, Makefile, load testing

---

## References

- [Debezium PostgreSQL connector docs](https://debezium.io/documentation/reference/stable/connectors/postgresql.html)
- [Delta Lake documentation](https://docs.delta.io)
- [Apache Kafka documentation](https://kafka.apache.org/documentation/)
- [Spark Structured Streaming guide](https://spark.apache.org/docs/latest/structured-streaming-programming-guide.html)