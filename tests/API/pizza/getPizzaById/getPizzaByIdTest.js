import { check, sleep } from "k6";
import { getPizzaById } from "../../../../interface/api/pizza/getPizzaById.js";
import { postPizza } from "../../../../interface/api/pizza/postPizza.js";
import { getScenarioConfig, getCommonThresholds, logTestStart, logTestEnd } from "../../testConfig.js";

export const options = {
  scenarios: {
    [__ENV.SCENARIO || "20iter-5vu"]: getScenarioConfig("getPizzaByIdTest"),
  },
  thresholds: getCommonThresholds({
    "http_req_duration{name:Pizza/GetById}": ["p(95)<600"],
  }),
};

export function setup() {
  const pizza = postPizza();
  const pizzaId = pizza?.pizza?.id;

  if (!Number.isInteger(pizzaId)) {
    throw new Error("Could not create a pizza for the get-by-ID test.");
  }

  return {
    pizzaId,
  };
}

export function getPizzaByIdTest(data) {
  logTestStart();

  const pizzaId = data.pizzaId;
  const pizza = getPizzaById(pizzaId);

  check(pizza, {
    "Returned pizza matches the requested ID": (value) => value?.id === pizzaId,
    "Returned pizza has a name": (value) => typeof value?.name === "string" && value.name.length > 0,
  });

  if (pizza?.name) {
    console.log(`Retrieved pizza ID: ${pizzaId} - "${pizza.name}"`);
  }

  sleep(1);
  logTestEnd();
}
