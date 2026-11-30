export interface Bindings {
  DB: D1Database;
  REALTIME_ROOM: DurableObjectNamespace;
  CORS_ORIGIN?: string;
  JWT_SECRET?: string;
}

export interface AuthVariables {
  userId: string;
  userEmail: string;
}

export type AppEnv = {
  Bindings: Bindings;
  Variables: AuthVariables;
};
