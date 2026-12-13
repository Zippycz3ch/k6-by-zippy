## Troubleshooting

### Common Docker Commands

Run the Compose commands from the repository's `docker` directory.

**Restart entire stack:**

```sh
cd docker
docker compose restart
```

**Restart individual service:**

```sh
docker compose restart influxdb
docker compose restart grafana
docker compose restart k6
docker compose restart quickpizza
```

**Stop and start stack:**

```sh
docker compose down
docker compose up -d --wait
```

`down` without `-v` preserves the InfluxDB and Grafana volumes.

**View container status:**

```sh
docker compose ps
```

**View logs:**

```sh
docker logs influxdb
docker logs grafana
docker logs k6
docker logs quickpizza

# Follow logs in real-time
docker logs -f grafana
```

**Rebuild k6 image after changes:**

```sh
docker compose up -d --build --wait k6
```

### Common Issues

- **Script not found:** Use the path inside the container, such as `/tests/API/apiSample.js`. See [Manual Test Execution](manual-test-execution.md).
- **Custom k6 image not found:** Rerun the setup script, or use the Compose rebuild command above.
- **InfluxDB unauthorized:** Set `K6_INFLUXDB_TOKEN` in `docker/.env` to a valid token for the existing `k6` bucket in `k6org`, then rerun setup. Setting a new value does not reset the token stored in InfluxDB. If `K6_INFLUXDB_TOKEN` is also exported in your shell, that value takes precedence.
- **Grafana rejects the default login:** Use the password set for the existing Grafana volume. Restarting or rebuilding the container does not reset it.
- **Dashboard shows no data:** Check that the time range includes your run and that the test name, scenario, release, and build filters match. For manual runs, check the tags in [Manual Test Execution](manual-test-execution.md). If the data source returns an error, check the Grafana and InfluxDB logs.
