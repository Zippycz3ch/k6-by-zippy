import { check, sleep } from "k6";
import { getDoughs } from "../../../../interface/api/pizza/getDoughs.js";
import { getScenarioConfig, getCommonThresholds, logTestStart, logTestEnd } from "../../testConfig.js";

export const options = {
  scenarios: {
    [__ENV.SCENARIO || "20iter-5vu"]: getScenarioConfig("getDoughsTest"),
  },
  thresholds: getCommonThresholds({
    "http_req_duration{name:Pizza/GetDoughs}": ["p(95)<600"],
  }),
};

export function getDoughsTest() {
  logTestStart();

  const doughs = getDoughs();
  check(doughs, {
    "Doughs response is a non-empty array": (value) => Array.isArray(value) && value.length > 0,
    "Doughs have IDs and names": (value) =>
      Array.isArray(value) && value.every((dough) => Number.isInteger(dough.ID ?? dough.id) && typeof dough.name === "string" && dough.name.length > 0),
  });

  if (Array.isArray(doughs)) {
    console.log(`Retrieved ${doughs.length} doughs`);
  }

  sleep(1);
  logTestEnd();
}

export function teardown() {
  console.log("Test completed");
}
