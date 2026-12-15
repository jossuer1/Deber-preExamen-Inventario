import { planProduction } from "./handler.ts";

Deno.serve((request) => planProduction(request, (key) => Deno.env.get(key)));
