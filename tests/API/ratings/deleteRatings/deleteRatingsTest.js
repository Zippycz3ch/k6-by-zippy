import { check, sleep } from "k6";
import { postPizza } from "../../../../interface/api/pizza/postPizza.js";
import { deleteRatings } from "../../../../interface/api/ratings/deleteRatings.js";
import { postRatings } from "../../../../interface/api/ratings/postRatings.js";
import { postLogin } from "../../../../interface/api/users/postLogin.js";
import { getMaxVUsConfig } from "../../../../helpers/getMaxVUsConfig.ts";
import { registerUsersForTest } from "../../../../helpers/registerUsersForTest.ts";
import { getScenarioConfig, getCommonThresholds, logTestStart, logTestEnd } from "../../testConfig.js";

export const options = {
  scenarios: {
    [__ENV.SCENARIO || "20iter-5vu"]: getScenarioConfig("deleteRatingsTest"),
  },
  thresholds: getCommonThresholds({
    "http_req_duration{name:Ratings/Delete}": ["p(95)<800"],
  }),
};

export function setup() {
  const maxVUs = getMaxVUsConfig(getScenarioConfig("deleteRatingsTest"));
  const users = registerUsersForTest(maxVUs);
  const tokens = users.map((user) => {
    const login = postLogin(user.username, user.password);
    if (typeof login?.token !== "string" || login.token.length === 0) {
      throw new Error(`Could not log in test user "${user.username}" for the ratings-delete test.`);
    }

    return login.token;
  });

  return { tokens };
}

export function deleteRatingsTest(data) {
  logTestStart();

  const token = data.tokens[__VU - 1];
  if (!token) {
    throw new Error(`No authenticated test user is available for VU ${__VU}.`);
  }

  const pizza = postPizza();
  const pizzaId = pizza?.pizza?.id;
  if (!Number.isInteger(pizzaId)) {
    throw new Error("Could not create a pizza for the ratings-delete test.");
  }

  const rating = postRatings(pizzaId, 5, token);
  if (!Number.isInteger(rating?.id)) {
    throw new Error("Could not create a rating for the ratings-delete test.");
  }

  const deleted = deleteRatings(rating.id, token);
  check(deleted, {
    "Rating deletion returns success": (value) => value === true,
  });

  sleep(1);
  logTestEnd();
}
