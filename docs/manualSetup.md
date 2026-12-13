## Manual Setup

Run these steps from the repository root with Docker running and the `docker compose` plugin installed. For the usual scripted flow, see [Quick Automated Setup](../readme.md#quick-automated-setup-recommended).

1. Create `docker/.env` with the InfluxDB token:

   ```dotenv
   K6_INFLUXDB_TOKEN=your-token
   ```

   On a fresh install, generate a random token, for example with `openssl rand -hex 32`. If an InfluxDB volume already exists, use its existing token. The token needs read and write access to the `k6` bucket in `k6org`. Do not commit it.

2. Leave the root `.env` unchanged to test the bundled QuickPizza instance. It is separate from `docker/.env` and supplies `BASEURL` and `PIZZA_TOKEN` to k6. If you target another instance, use a URL reachable from inside the k6 container and do not commit private credentials to the tracked root `.env`.

3. Build and start the stack:

   ```sh
   cd docker
   docker compose up -d --build --wait
   ```

   Compose initializes InfluxDB on first use. Grafana provisions the InfluxDB data source and dashboards automatically. After changing either environment file, rerun this command to apply the new configuration; a plain `restart` does not apply environment changes.

4. Visit [Grafana](http://localhost:3000/dashboards). See [default local credentials](../readme.md#default-local-credentials) and [Manual Test Execution](manual-test-execution.md) for k6 commands.
