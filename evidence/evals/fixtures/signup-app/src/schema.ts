import { z } from "zod";

export const signupSchema = z.object({
  name: z.string().min(1),
  password: z.string().min(12),
});

export type Signup = z.infer<typeof signupSchema>;
