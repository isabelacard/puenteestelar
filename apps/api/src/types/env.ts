export interface Bindings {
  DB: D1Database;
  REALTIME_ROOM: DurableObjectNamespace;
  CORS_ORIGIN?: string;
  JWT_SECRET?: string;
  EMAIL_PROVIDER?: 'brevo' | 'console';
  BREVO_API_KEY?: string;
  EMAIL_FROM_ADDRESS?: string;
  EMAIL_FROM_NAME?: string;
  APP_PUBLIC_URL?: string;
}

export interface AuthVariables {
  userId: string;
  userEmail: string;
}

export type AppEnv = {
  Bindings: Bindings;
  Variables: AuthVariables;
};
