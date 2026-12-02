import { describe, it, expect } from "vitest";
import { User, pairs } from "./index.js";
describe("web", () => {
  it("validates", () => expect(User.safeParse({ name: "a", email: "a@b.co" }).success).toBe(true));
  it("pairs", () => expect(pairs([1, 2, 3])).toEqual([[1, 2], [3]]));
});
