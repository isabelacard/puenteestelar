export interface Bindings {
  DB: D1Database;
  REALTIME_ROOM: DurableObjectNamespace;
  CORS_ORIGIN?: string;
}

export type AppEnv = {
  Bindings: Bindings;
};
