import { common } from '@kit.AbilityKit';
import { resolveAppResourceText } from '../resources/AppResourceText';
import { BrowserQrScanResult, BrowserQrScanService } from '../../services/browser/BrowserQrScanService';
import {
  BrowserWifiQrCodeService,
  BrowserWifiQrCredentials
} from '../../services/browser/BrowserWifiQrCodeService';
import { BrowserClipboardService } from '../../services/share/BrowserClipboardService';

export type BrowserQrScanNavigationTarget = 'scanned_url' | 'account_settings';
export type BrowserQrScanSurface = 'desktop_login_confirm' | 'wifi_credentials';
export type BrowserWifiQrResultAction = 'copy_password' | 'dismiss';
export type BrowserDesktopLoginConfirmAction = 'cancel' | 'confirm';

export interface BrowserQrScanSessionSnapshot {
  desktopLoginConfirming: boolean;
  desktopLoginUid: string;
  desktopLoginDisplayName: string;
  desktopLoginAvatarUri: string;
  wifiCredentials: BrowserWifiQrCredentials | undefined;
}

export interface BrowserQrScanShell {
  publishSnapshot: (snapshot: BrowserQrScanSessionSnapshot) => void;
  showToast: (message: string) => void;
  openNavigation: (target: BrowserQrScanNavigationTarget, value: string) => void;
  setSurfaceVisible: (surface: BrowserQrScanSurface, visible: boolean) => void;
  /**
   * Optional in-place Huawei login. Returning true means the shell kept the staged
   * desktop-login payload and will resume it after sign-in, so the coordinator must not
   * navigate away or toast over that sheet.
   */
  requestAccountSignIn?: () => boolean;
}

export const DEFAULT_BROWSER_QR_SCAN_SESSION_SNAPSHOT: BrowserQrScanSessionSnapshot = {
  desktopLoginConfirming: false,
  desktopLoginUid: '',
  desktopLoginDisplayName: '',
  desktopLoginAvatarUri: '',
  wifiCredentials: undefined
};

export class BrowserQrScanCoordinator {
  private readonly shell: BrowserQrScanShell;
  private readonly qrScanService: BrowserQrScanService;
  private readonly wifiQrCodeService: BrowserWifiQrCodeService;
  private readonly clipboardService: BrowserClipboardService;
  private snapshot: BrowserQrScanSessionSnapshot = DEFAULT_BROWSER_QR_SCAN_SESSION_SNAPSHOT;
  constructor(
    shell: BrowserQrScanShell,
    qrScanService?: BrowserQrScanService,
    wifiQrCodeService?: BrowserWifiQrCodeService,
    clipboardService?: BrowserClipboardService
  ) {
    this.shell = shell;
    this.qrScanService = qrScanService ?? new BrowserQrScanService();
    this.wifiQrCodeService = wifiQrCodeService ?? new BrowserWifiQrCodeService();
    this.clipboardService = clipboardService ?? new BrowserClipboardService();
  }

  async scan(context: common.Context, preferAlbum: boolean = false): Promise<void> {
    const result = await this.qrScanService.scan(context, preferAlbum);
    this.applyScanResult(result);
  }

  handleDesktopLoginConfirmAction(action: BrowserDesktopLoginConfirmAction): void {
    this.shell.setSurfaceVisible('desktop_login_confirm', false);
  }

  handleWifiResultAction(action: BrowserWifiQrResultAction): void {
    if (action === 'copy_password') {
      void this.copyWifiPassword();
      return;
    }
    this.shell.setSurfaceVisible('wifi_credentials', false);
  }

  private async copyWifiPassword(): Promise<void> {
    const password = this.snapshot.wifiCredentials?.password ?? '';
    const result = await this.clipboardService.copyText({
      value: password,
      emptyMessage: resolveAppResourceText($r('app.string.browser_browser_qr_scan_coordinator_004')),
      successMessage: resolveAppResourceText($r('app.string.browser_browser_qr_scan_coordinator_003')),
      failureMessage: resolveAppResourceText($r('app.string.browser_browser_qr_scan_coordinator_008'))
    });
    this.shell.showToast(result.message);
  }

  handleSurfaceDismissed(surface: BrowserQrScanSurface): void {
    if (this.snapshot.wifiCredentials === undefined) {
      return;
    }
    this.snapshot = {
      desktopLoginConfirming: this.snapshot.desktopLoginConfirming,
      desktopLoginUid: this.snapshot.desktopLoginUid,
      desktopLoginDisplayName: this.snapshot.desktopLoginDisplayName,
      desktopLoginAvatarUri: this.snapshot.desktopLoginAvatarUri,
      wifiCredentials: undefined
    };
    this.publishSnapshot();
  }

  resetSession(): void {
    this.snapshot = {
      desktopLoginConfirming: false,
      desktopLoginUid: '',
      desktopLoginDisplayName: '',
      desktopLoginAvatarUri: '',
      wifiCredentials: undefined
    };
    this.publishSnapshot();
  }

  private applyScanResult(result: BrowserQrScanResult): void {
    if (result.status === 'canceled') {
      return;
    }
    if (result.status !== 'success') {
      this.showToastIfPresent(result.message);
      return;
    }
    if (this.wifiQrCodeService.isWifiPayload(result.value)) {
      this.applyWifiPayload(result.value);
      return;
    }
    this.shell.openNavigation('scanned_url', result.value);
  }

  private applyWifiPayload(value: string): void {
    let credentials: BrowserWifiQrCredentials;
    try {
      credentials = this.wifiQrCodeService.parsePayload(value);
    } catch (error) {
      this.shell.showToast(this.resolveErrorMessage(error as Error, resolveAppResourceText($r('app.string.browser_browser_qr_scan_coordinator_009'))));
      return;
    }
    this.snapshot = {
      desktopLoginConfirming: false,
      desktopLoginUid: '',
      desktopLoginDisplayName: '',
      desktopLoginAvatarUri: '',
      wifiCredentials: credentials
    };
    this.publishSnapshot();
    this.shell.setSurfaceVisible('wifi_credentials', true);
  }

  private publishSnapshot(): void {
    this.shell.publishSnapshot(this.snapshot);
  }

  private showToastIfPresent(message: string): void {
    if (message.trim().length > 0) {
      this.shell.showToast(message);
    }
  }

  private resolveErrorMessage(error: Error, fallback: string): string {
    return error.message.length > 0 ? error.message : fallback;
  }
}
