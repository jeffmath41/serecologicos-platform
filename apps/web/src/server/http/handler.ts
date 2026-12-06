import "server-only";
import { errorResponse } from "./errors";
import { log } from "./logger";

/** Wraps a route handler with request ids, timing, structured logs and the error contract. */
export function withApi(handler: (requestId: string, request: Request) => Promise<Response>) {
  return async (request: Request): Promise<Response> => {
    const requestId = crypto.randomUUID();
    const started = performance.now();
    try {
      const response = await handler(requestId, request);
      response.headers.set("X-Request-Id", requestId);
      response.headers.set("Cache-Control", "no-store");
      log("info", "http.request", { request_id: requestId, path: new URL(request.url).pathname, result: response.status, duration_ms: Math.round(performance.now() - started) });
      return response;
    } catch (error) {
      const response = errorResponse(error, requestId);
      log(response.status >= 500 ? "error" : "warn", "http.request", { request_id: requestId, path: new URL(request.url).pathname, result: response.status, duration_ms: Math.round(performance.now() - started) });
      return response;
    }
  };
}
