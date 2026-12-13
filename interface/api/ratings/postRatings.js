import http from "k6/http";
import { check201 } from "../../../helpers/API/checkResponse.ts";

export function postRatings(pizzaId, stars, token = __ENV.PIZZA_TOKEN) {
  const payload = JSON.stringify({
    pizza_id: pizzaId,
    stars: stars,
  });

  const params = {
    headers: {
      Authorization: `Bearer ${token}`,
      "Content-Type": "application/json",
    },
    tags: { name: "Ratings/Create" },
  };

  const url = `${__ENV.BASEURL}/api/ratings`;
  const res = http.post(url, payload, params);

  const { data } = check201(res, params.tags.name);

  return data;
}
