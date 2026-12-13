import { check, sleep } from "k6";
import { postRatings } from "../../../../interface/api/ratings/postRatings.js";
import { postPizza } from "../../../../interface/api/pizza/postPizza.js";
import { getScenarioConfig, getCommonThresholds, logTestStart, logTestEnd } from "../../testConfig.js";

export const options = {
  scenarios: {
    [__ENV.SCENARIO || "20iter-5vu"]: getScenarioConfig("postRatingsTest"),
  },
  thresholds: getCommonThresholds({
    "http_req_duration{name:Ratings/Create}": ["p(95)<800"],
  }),
};

export function setup() {
  const pizza = postPizza();
  const pizzaId = pizza?.pizza?.id;

  if (!Number.isInteger(pizzaId)) {
    throw new Error("Could not create a pizza for the ratings test.");
  }

  return {
    pizzaId,
  };
}

export function postRatingsTest(data) {
  logTestStart();

  const pizzaId = data.pizzaId;

  const stars = Math.floor(Math.random() * 5) + 1;
  const rating = postRatings(pizzaId, stars);

  check(rating, {
    "Created rating has an ID": (value) => Number.isInteger(value?.id),
    "Created rating matches the requested pizza and stars": (value) =>
      value?.pizza_id === pizzaId && value.stars === stars,
  });

  if (rating?.id) {
    console.log(`Created rating ID: ${rating.id} - ${stars} stars for pizza ${pizzaId}`);
  }

  sleep(1);
  logTestEnd();
}
