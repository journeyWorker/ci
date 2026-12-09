import { expect, test } from "bun:test";
import { existsSync } from "node:fs";

// Runs only in the self-test job that checks out `/fixtures/ts-sparse/` alone.
test("the sparse checkout leaves out the other fixtures", () => {
  expect(existsSync("package.json")).toBe(true);
  expect(existsSync("../ts")).toBe(false);
  expect(existsSync("../rust")).toBe(false);
});
