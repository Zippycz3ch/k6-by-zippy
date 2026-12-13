import { check, sleep } from "k6";
import { getTools } from "../../../../interface/api/pizza/getTools.js";
import { getScenarioConfig, getCommonThresholds, logTestStart, logTestEnd } from "../../testConfig.js";

export const options = {
  scenarios: {
    [__ENV.SCENARIO || "20iter-5vu"]: getScenarioConfig("getToolsTest"),
  },
  thresholds: getCommonThresholds({
    "http_req_duration{name:Pizza/GetTools}": ["p(95)<600"],
  }),
};

export function getToolsTest() {
  logTestStart();

  const tools = getTools();
  check(tools, {
    "Tools response is a non-empty array": (value) => Array.isArray(value) && value.length > 0,
    "Tools are non-empty strings": (value) =>
      Array.isArray(value) && value.every((tool) => typeof tool === "string" && tool.length > 0),
  });

  if (Array.isArray(tools)) {
    console.log(`Retrieved ${tools.length} tools`);
  }

  sleep(1);
  logTestEnd();
}
