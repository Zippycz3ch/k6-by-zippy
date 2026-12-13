## Manual Test Execution

Start the stack with [automated setup](../readme.md#quick-automated-setup-recommended) or [manual setup](manualSetup.md) first. These commands run k6 inside the existing container. The examples use Bash line continuations (`\`); in PowerShell, put each command on one line without the backslashes.

### API Tests

Endpoint tests accept `SCENARIO` via `-e`:

- `1iter` - Single iteration, 1 VU
- `10iter-1vu` - 10 iterations, 1 VU
- `20iter-1vu`, `20iter-5vu`, `20iter-10vu` - 20 iterations with variable VUs
- `100iter-1vu`, `100iter-5vu`, `100iter-10vu` - 100 iterations with variable VUs
- `breakpoint` - Ramps from 1 to 100 VUs over 10 minutes

Endpoint tests default to `20iter-5vu`. The API showcase (`apiSample.js`) uses a fixed 10 iterations with 1 VU and does not read `SCENARIO`.

```sh
# API showcase
docker exec k6 k6 run /tests/API/apiSample.js \
  --tag testName=K6-API-apiSample --tag project=quickPizza --tag testType=K6-API \
  --tag release=dev --tag buildId=12345678

# Endpoint test with an explicit scenario
docker exec k6 k6 run -e SCENARIO=1iter /tests/API/pizza/getDoughs/getDoughsTest.js \
  --tag testName=getDoughsTest --tag project=quickPizza --tag testType=K6-API \
  --tag release=dev --tag buildId=12345678
```

### UI Tests

The configurable UI script (`uiTest.js`) requires `SCENARIO`: `1iter-1vu`, `10iter-1vu`, or `20iter-1vu`. The interactive runners default to `20iter-1vu`; the script itself has no scenario default. Pass `path` and `testName` from [data.json](../tests/UI/quickPizza/data.json) to select a page. The UI showcase (`uiSample.ts`) always tests the home page with 10 iterations and 1 VU.

```sh
# UI showcase
docker exec k6 k6 run -e project=quickPizza /tests/UI/uiSample.ts \
  --tag testName=K6-UI-quickPizzaSample --tag project=quickPizza --tag testType=K6-UI \
  --tag release=dev --tag buildId=12345678

# One iteration of the login page
docker exec k6 k6 run -e SCENARIO=1iter-1vu -e path=/login -e testName=loginPage \
  -e project=quickPizza /tests/UI/uiTest.js \
  --tag testName=loginPage --tag project=quickPizza --tag testType=K6-UI \
  --tag release=dev --tag buildId=12345678
```

`-e` sets script inputs; `--tag` labels the metrics for Grafana. UI screenshots are saved in the ignored `screenshots/` directory, under `quickPizza/` by default. Pass `-e project=yourProject` to use another subfolder.
