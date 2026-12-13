import http from "k6/http";
import { check, sleep } from "k6";

export const options = {
  thresholds: {
    checks: ["rate>0.99"],
    http_req_duration: ["p(95)<1000"],
    http_req_failed: ["rate<0.01"],
  },
  scenarios: {
    default: {
      executor: "shared-iterations",
      vus: 1,
      iterations: 10,
      maxDuration: "5m",
      exec: "apiSampleTest",
    },
  },
};

export function setup() {
  const baseUrl = __ENV.BASEURL;
  const token = __ENV.PIZZA_TOKEN;

  if (!baseUrl || !token) {
    throw new Error("BASEURL and PIZZA_TOKEN must be set to run the API sample.");
  }

  return { baseUrl, token };
}

export function apiSampleTest(data) {
  const { baseUrl, token } = data;
  const testName = "API Sample - Get Doughs";

  console.log(`--- Starting: ${testName} | ITER ${__ITER} | VU ${__VU} ---`);

  // Make API request with auth header
  const url = `${baseUrl}/api/doughs`;
  console.log(`[API TEST] Full URL: ${url}`);
  const params = {
    headers: {
      Authorization: `Bearer ${token}`,
    },
  };
  const res = http.get(url, params);
  const { body } = res;
  const hasBody = typeof body === "string" && body.length > 0;
  let payload;
  if (hasBody) {
    try {
      payload = JSON.parse(body);
    } catch (error) {
      console.error(`${testName} - Could not parse response JSON: ${error.message}`);
    }
  }
  const doughs = payload?.doughs;

  check(res, {
    [`${testName} - Response status is 200`]: (r) => r.status === 200,
    [`${testName} - Response has body`]: () => hasBody,
    [`${testName} - Response is JSON`]: () => payload !== undefined,
    [`${testName} - Response contains a non-empty doughs array`]: () => Array.isArray(doughs) && doughs.length > 0,
    [`${testName} - Doughs have IDs and names`]: () =>
      Array.isArray(doughs) &&
      doughs.every((dough) => Number.isInteger(dough?.ID ?? dough?.id) && typeof dough?.name === "string" && dough.name.length > 0),
  });

  sleep(1);
  console.log(`--- Finished: ${testName} | ITER ${__ITER} | VU ${__VU} ---`);
}
