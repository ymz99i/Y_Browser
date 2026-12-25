export class HuaweiSpaceBookmarkSyncError extends Error {
  readonly retryable: boolean;
  readonly progressCode?: number;
  readonly code?: number;


  constructor(message: string, retryable: boolean, progressCode?: number, nativeCode?: number) {
    super(message);
    this.retryable = retryable;
    this.progressCode = progressCode;
    this.code = nativeCode;
  }
}

export function isRetryableHuaweiSpaceBookmarkSyncError(error: Error): boolean {
  return error instanceof HuaweiSpaceBookmarkSyncError && error.retryable;
}
