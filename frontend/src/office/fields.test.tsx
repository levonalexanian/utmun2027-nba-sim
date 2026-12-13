import { expect, it } from "vitest";
import { searchText } from "./fields";

it.each([
  ["T.J. McConnell", "tj mcconnell"],
  ["De’Aaron Fox", "deaaron"],
  ["Luka Dončić", "luka-doncic"],
  ["D'Angelo", "dangelo"],
])("matches simplified searches for %s", (name, query) => {
  expect(searchText(name)).toContain(searchText(query));
});
