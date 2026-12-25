export interface EntitlementContext {
  dataScope: string;
  privacyMode: string;
  loggedIn?: boolean;
  currentUsage?: number;
}
