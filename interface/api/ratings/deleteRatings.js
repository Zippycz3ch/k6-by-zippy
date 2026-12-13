import http from "k6/http";
import { check204 } from "../../../helpers/API/checkResponse.ts";

export function deleteRatings(ratingId, token = __ENV.PIZZA_TOKEN) {
  const params = {
    headers: {
      Authorization: `Bearer ${token}`,
    },
    tags: { name: "Ratings/Delete" },
  };

  const res = http.del(`${__ENV.BASEURL}/api/ratings/${ratingId}`, null, params);

  const { checks } = check204(res, params.tags.name);

  return checks;
}
