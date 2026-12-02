import { Hono } from "hono";
import { z } from "zod";

const Greeting = z.object({ name: z.string().min(1) });

export const app = new Hono();

app.get("/health", (c) => c.json({ status: "ok" }));

app.post("/greet", async (c) => {
  const parsed = Greeting.safeParse(await c.req.json());
  if (!parsed.success) return c.json({ error: parsed.error.flatten() }, 400);
  return c.json({ message: `hello ${parsed.data.name}` });
});

export default { port: 3000, fetch: app.fetch };
