import { expect, test } from "bun:test";
import { app } from "./index";

test("health", async () => {
  const res = await app.request("/health");
  expect(await res.json()).toEqual({ status: "ok" });
});

test("greet validates input", async () => {
  const res = await app.request("/greet", { method: "POST", body: JSON.stringify({ name: "" }) });
  expect(res.status).toBe(400);
});
