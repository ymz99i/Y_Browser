import { AiraSystemHttpRequest } from '../network/AiraSystemHttpRequest';
import { http } from '@kit.NetworkKit';
import { resolveAppResourceText } from '../../core/resources/AppResourceText';
import {
  CrossDeviceTabPresenceDevice,
  CrossDeviceTabPresenceListResult,
  CrossDeviceTabPresenceLocalDevice,
  CrossDeviceTabPresenceTab
} from '../../core/deviceTabs/CrossDeviceTabPresenceModels';

const AIRA_DEVICE_TABS_TIMEOUT_MS: number = 15000;

interface CrossDeviceTabPresencePersonalServerPublishBody {
  device: CrossDeviceTabPresenceLocalDevice;
  tabs: CrossDeviceTabPresenceTab[];
}

class CrossDeviceTabPresenceEmptyBody {
}

interface CrossDeviceTabPresenceApiResponse {
  ok?: boolean;
  code?: string;
  message?: string;
  serverTime?: number;
  onlineWindowMs?: number;
  devices?: Object[];
}

export interface CrossDeviceTabPresenceHttpAdapter {
  post(
    url: string,
    body: Object,
    timeoutMs: number,
    authorizationHeader?: string
  ): Promise<Object | string | null | undefined>;
}

export class CrossDeviceTabPresenceApiError extends Error {
  readonly code: string;

  constructor(code: string, message: string) {
    super(message);
    this.code = code;
  }
}

class NetworkCrossDeviceTabPresenceHttpAdapter implements CrossDeviceTabPresenceHttpAdapter {
  async post(
    url: string,
    body: Object,
    timeoutMs: number,
    authorizationHeader?: string
  ): Promise<Object | string | null | undefined> {
    const request = new AiraSystemHttpRequest('device_tabs');
    try {
      const headers: Record<string, string> = {
        'Accept': 'application/json',
        'Content-Type': 'application/json; charset=utf-8',
        'User-Agent': 'AiraBrowser/1.0'
      };
      const normalizedAuthorizationHeader = authorizationHeader?.trim() ?? '';
      if (normalizedAuthorizationHeader.length > 0) {
        headers.Authorization = normalizedAuthorizationHeader;
      }
      const response = await request.request(url, {
        method: http.RequestMethod.POST,
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: timeoutMs,
        readTimeout: timeoutMs,
        usingCache: false,
        header: headers,
        extraData: JSON.stringify(body)
      });
      if (typeof response.result === 'string' || typeof response.result === 'object') {
        return response.result as string | Object | null | undefined;
      }
      const fallback: CrossDeviceTabPresenceApiResponse = {
        ok: false,
        code: 'http_error',
        message: resolveAppResourceText($r('app.string.device_tabs_request_failed', response.responseCode))
      };
      return fallback;
    } finally {
      request.destroy();
    }
  }
}

export class CrossDeviceTabPresenceApiService {
  private readonly adapter: CrossDeviceTabPresenceHttpAdapter;

  constructor(
    adapter?: CrossDeviceTabPresenceHttpAdapter,
  ) {
    this.adapter = adapter ?? new NetworkCrossDeviceTabPresenceHttpAdapter();
  }

  async publishPersonalServer(
    baseUrl: string,
    deviceToken: string,
    device: CrossDeviceTabPresenceLocalDevice,
    tabs: CrossDeviceTabPresenceTab[]
  ): Promise<void> {
    const body: CrossDeviceTabPresencePersonalServerPublishBody = {
      device: device,
      tabs: tabs
    };
    const response = await this.postPersonalServer(baseUrl, deviceToken, '/publish', body);
    this.requireSuccess(response, resolveAppResourceText($r('app.string.device_tabs_server_publish_failed')));
  }

  async listPersonalServer(
    baseUrl: string,
    deviceToken: string
  ): Promise<CrossDeviceTabPresenceListResult> {
    const response = await this.postPersonalServer(
      baseUrl,
      deviceToken,
      '/list',
      new CrossDeviceTabPresenceEmptyBody()
    );
    this.requireSuccess(response, resolveAppResourceText($r('app.string.device_tabs_server_read_failed')));
    return this.parseListResult(response);
  }

  async clearPersonalServer(baseUrl: string, deviceToken: string): Promise<void> {
    const response = await this.postPersonalServer(
      baseUrl,
      deviceToken,
      '/clear',
      new CrossDeviceTabPresenceEmptyBody()
    );
    this.requireSuccess(response, resolveAppResourceText($r('app.string.device_tabs_server_clear_failed')));
  }

  private async postPersonalServer(
    baseUrl: string,
    deviceToken: string,
    path: string,
    body: Object
  ): Promise<CrossDeviceTabPresenceApiResponse> {
    const normalizedBaseUrl = baseUrl.trim().replace(/\/+$/, '');
    const normalizedToken = deviceToken.trim();
    if (normalizedBaseUrl.length === 0 || normalizedToken.length === 0) {
      throw new CrossDeviceTabPresenceApiError(
        'personal_server_auth_required',
        resolveAppResourceText($r('app.string.device_tabs_server_reconnect'))
      );
    }
    return await this.postUrl(
      `${normalizedBaseUrl}/v1/device-tabs${path}`,
      body,
      `Bearer ${normalizedToken}`
    );
  }

  private async postUrl(
    url: string,
    body: Object,
    authorizationHeader?: string
  ): Promise<CrossDeviceTabPresenceApiResponse> {
    const value = await this.adapter.post(
      url,
      body,
      AIRA_DEVICE_TABS_TIMEOUT_MS,
      authorizationHeader
    );
    if (value === undefined || value === null) {
      throw new Error(resolveAppResourceText($r('app.string.device_tabs_empty_response')));
    }
    if (typeof value === 'string') {
      try {
        return JSON.parse(value) as CrossDeviceTabPresenceApiResponse;
      } catch (_error) {
        throw new Error(resolveAppResourceText($r('app.string.device_tabs_bad_response')));
      }
    }
    return value as CrossDeviceTabPresenceApiResponse;
  }

  private parseListResult(response: CrossDeviceTabPresenceApiResponse): CrossDeviceTabPresenceListResult {
    const devices: CrossDeviceTabPresenceDevice[] = [];
    const rawDevices = response.devices ?? [];
    rawDevices.forEach((raw: Object): void => {
      const device = this.parseDesktopDevice(raw);
      if (device !== undefined) {
        devices.push(device);
      }
    });
    return {
      serverTime: this.normalizeNumber(response.serverTime, Date.now()),
      onlineWindowMs: this.normalizeNumber(response.onlineWindowMs, 120000),
      devices: devices
    };
  }

  private requireSuccess(response: CrossDeviceTabPresenceApiResponse, fallback: string): void {
    if (response.ok === true) {
      return;
    }
    const message = response.message?.trim() ?? '';
    throw new CrossDeviceTabPresenceApiError(
      response.code?.trim() ?? '',
      message.length > 0 ? message : fallback
    );
  }

  private parseDesktopDevice(value: Object): CrossDeviceTabPresenceDevice | undefined {
    const raw = value as Record<string, Object | string | boolean | number | undefined | null>;
    const deviceId = String(raw.deviceId ?? '').trim();
    if (deviceId.length === 0 || String(raw.deviceKind ?? '') !== 'desktop') {
      return undefined;
    }
    const tabs: CrossDeviceTabPresenceTab[] = [];
    if (Array.isArray(raw.tabs)) {
      (raw.tabs as Object[]).forEach((tabValue: Object): void => {
        const tab = this.parseTab(tabValue);
        if (tab !== undefined) {
          tabs.push(tab);
        }
      });
    }
    return {
      deviceId: deviceId,
      deviceKind: 'desktop',
      deviceName: String(raw.deviceName ?? '').trim(),
      platform: String(raw.platform ?? '').trim(),
      model: String(raw.model ?? '').trim(),
      browserName: String(raw.browserName ?? '').trim(),
      browserVersion: String(raw.browserVersion ?? '').trim(),
      tabs: tabs,
      tabCount: this.normalizeNumber(raw.tabCount, tabs.length),
      updatedAt: this.normalizeNumber(raw.updatedAt, 0),
      expiresAt: this.normalizeNumber(raw.expiresAt, 0),
      freshnessMs: this.normalizeNumber(raw.freshnessMs, 0)
    };
  }

  private parseTab(value: Object): CrossDeviceTabPresenceTab | undefined {
    const raw = value as Record<string, Object | string | boolean | number | undefined | null>;
    const url = this.normalizeHttpUrl(String(raw.url ?? ''));
    if (url.length === 0) {
      return undefined;
    }
    return {
      title: String(raw.title ?? '').trim(),
      url: url,
      active: raw.active === true,
      lastActiveAt: this.normalizeNumber(raw.lastActiveAt, 0),
      windowOrder: this.normalizeNumber(raw.windowOrder, 0),
      tabOrder: this.normalizeNumber(raw.tabOrder, 0)
    };
  }

  private normalizeHttpUrl(value: string): string {
    const url = value.trim();
    const lower = url.toLowerCase();
    if (!lower.startsWith('http://') && !lower.startsWith('https://')) {
      return '';
    }
    const schemeEnd = url.indexOf('://');
    const authorityStart = schemeEnd + 3;
    let authorityEnd = url.length;
    const separators: string[] = ['/', '?', '#'];
    separators.forEach((separator: string): void => {
      const index = url.indexOf(separator, authorityStart);
      if (index >= 0 && index < authorityEnd) {
        authorityEnd = index;
      }
    });
    const authority = url.slice(authorityStart, authorityEnd);
    if (authority.length === 0 || authority.includes('@')) {
      return '';
    }
    return url;
  }

  private normalizeNumber(value: Object | string | boolean | number | undefined | null, fallback: number): number {
    const normalized = Number(value ?? fallback);
    return Number.isFinite(normalized) && normalized >= 0 ? normalized : fallback;
  }
}
