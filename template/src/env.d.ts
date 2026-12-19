// Environment variables the app reads; only src/config.ts may read them.
interface ImportMetaEnv {
  readonly VITE_APP_NAME?: string;
}
