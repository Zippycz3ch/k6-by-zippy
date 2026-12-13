# k6custom Performance Testing Stack

Complete local environment for API and UI performance testing using Grafana k6, InfluxDB v2.x and Grafana dashboards.

Tests run against local QuickPizza API instance included in Docker stack.

The default services bind to localhost. Change passwords before exposing them outside your machine.

## Based on

- [k6](https://k6.io/)
- [Grafana](https://grafana.com/)
- [InfluxDB](https://www.influxdata.com/)
- [QuickPizza](https://github.com/grafana/quickpizza)

---

### Screenshots

<div align="center">
<table>
  <tr>
    <td align="center"><img src="docs/screenshots/dashboard1.png" width="200" alt="Grafana Dashboard"/><br/>Provisioned dashboard for UI performance testing</td>
    <td align="center"><img src="docs/screenshots/testRunner.png" width="200" alt="Test Runner"/><br/>Interactive runner for batch and configured test execution</td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/breakpoint.png" width="200" alt="Breakpoint Test"/><br/>Breakpoint test results</td>
    <td align="center"><img src="docs/screenshots/longTermAggregation.png" width="200" alt="Long-term Aggregation"/><br/>Long-term metrics aggregation view</td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/compareResultsAPI.png" width="200" alt="API Release Comparison"/><br/>API release comparison - Compare two releases</td>
    <td align="center"><img src="docs/screenshots/compareResultsUI.png" width="200" alt="UI Release Comparison"/><br/>UI release comparison - Compare two releases</td>
  </tr>
</table>
</div>

---

## Quick Automated Setup (Recommended)

Start Docker before running setup. You need Docker with the `docker compose` plugin and support for `up --wait`. On Linux and macOS, Bash setup also needs `openssl` to generate the token.

Clone the repository:

```sh
git clone https://github.com/Zippycz3ch/k6-by-zippy
cd k6-by-zippy
```

### Windows

```powershell
.\setup-k6custom.ps1
```

### Linux/macOS

```sh
./setup-k6custom.sh
```

After the services start, setup asks whether to run the showcase API and browser tests (`Y/n`; press Enter to run them). To run them without prompting, use `./setup-k6custom.sh --smoke` or `.\setup-k6custom.ps1 -Smoke`. Otherwise, non-interactive runs skip the tests.

The setup scripts build the custom k6 image, start the services, and wait for them to be ready. InfluxDB initializes on first use, and Grafana provisions its data source and dashboards automatically. If neither `docker/.env` nor `K6_INFLUXDB_TOKEN` is supplied, setup generates a token and saves it in `docker/.env`, which is ignored by Git.

If you already have an initialized InfluxDB volume from the old setup, set `K6_INFLUXDB_TOKEN` in `docker/.env` to your existing token before running setup. The scripts do not reset existing volumes or credentials.

### Default local credentials

These apply to fresh volumes. Existing volumes retain their logins.

InfluxDB:

- Username: `k6user`
- Password: `k6password`
- Organization: `k6org`
- Bucket: `k6`

Grafana:

- Username: `admin`
- Password: `admin`

---

## Running Tests

### Test Runner (Recommended)

Interactive test runner for both API and UI tests.

#### Windows

```powershell
.\testRunner.ps1
```

#### Linux/macOS

```sh
./testRunner.sh
```

#### Features

Choose API or UI, a scenario, and either all tests or a numbered range. The runner discovers API `*Test.js` files and reads UI routes from [data.json](tests/UI/quickPizza/data.json). It tags the run with a release (default `dev`) and an eight-digit build ID (generated if omitted). If any k6 run fails, the runner exits nonzero.

### View Results

**Grafana dashboards:** [http://localhost:3000/dashboards](http://localhost:3000/dashboards)

Start with **K6 - API - Live** or **K6 - UI - Live**. For showcase runs, select release `setup` and build ID `00000000`; for other runs, use the release and build ID reported by the runner. Set the time range to include your run.

Additional services:

- InfluxDB: [http://localhost:8086](http://localhost:8086)
- QuickPizza API: [http://localhost:3333](http://localhost:3333)

## Dependency Notes

- InfluxDB stays on 2.x because the Grafana dashboards query it using Flux.
- The custom k6 build and browser image use the same k6 version. The InfluxDB output extension is pinned to a k6 v2-compatible upstream revision until a compatible release is tagged.
- Run `npm ci` and `npm run typecheck` from the repository root to check the JavaScript and TypeScript in `tests/`, `helpers/`, and `interface/`. The typecheck does not emit files; k6 still runs the tests in Docker.

## Additional Documentation

- [Manual Test Execution](docs/manual-test-execution.md)
- [Manual Setup Guide](docs/manualSetup.md)
- [Troubleshooting](docs/troubleshooting.md)

---
