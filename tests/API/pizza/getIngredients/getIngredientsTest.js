import { check, sleep } from "k6";
import { getIngredients } from "../../../../interface/api/pizza/getIngredients.js";
import { getScenarioConfig, getCommonThresholds, logTestStart, logTestEnd } from "../../testConfig.js";

export const options = {
  scenarios: {
    [__ENV.SCENARIO || "20iter-5vu"]: getScenarioConfig("getIngredientsTest"),
  },
  thresholds: getCommonThresholds({
    "http_req_duration{name:Pizza/GetIngredients}": ["p(95)<600"],
  }),
};

export function getIngredientsTest() {
  logTestStart();

  const ingredients = getIngredients("topping");
  check(ingredients, {
    "Ingredients response is a non-empty array": (value) => Array.isArray(value) && value.length > 0,
    "Ingredients have IDs and names": (value) =>
      Array.isArray(value) && value.every((ingredient) => Number.isInteger(ingredient.ID ?? ingredient.id) && typeof ingredient.name === "string" && ingredient.name.length > 0),
  });

  if (Array.isArray(ingredients)) {
    console.log(`Retrieved ${ingredients.length} topping ingredients`);
  }

  sleep(1);
  logTestEnd();
}
