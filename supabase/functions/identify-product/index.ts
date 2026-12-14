import { identifyProduct } from "./handler.ts";

Deno.serve((request) => identifyProduct(request, (key) => Deno.env.get(key)));
