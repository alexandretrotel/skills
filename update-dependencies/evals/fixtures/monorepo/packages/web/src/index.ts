import { z } from "zod";
import { format } from "date-fns";
import chunk from "lodash/chunk.js";

export const User = z.object({ name: z.string().min(1), email: z.string().email() });
export const today = () => format(new Date(), "yyyy-MM-dd");
export const pairs = <T>(xs: T[]) => chunk(xs, 2);
