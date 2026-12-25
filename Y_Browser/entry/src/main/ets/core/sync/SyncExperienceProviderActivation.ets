import { AiraSyncSettings } from '../../common/models/AiraSyncModels';
import { SyncService } from '../../services/sync/SyncService';
import { HuaweiCloudSyncErrorMessageService } from '../../services/sync/HuaweiCloudSyncErrorMessageService';
import {
  SyncActivationProvider,
  SyncActivationResult,
  SyncActivationResultType,
  SyncActivationWebdavSaveParams
} from './SyncActivationModels';

export type SyncExperienceHuaweiIdentityChangeHandler = (uid: string) => Promise<void>;


export class SyncExperienceProviderActivation {
  private syncService: SyncService;
  private huaweiCloudErrorMessageService: HuaweiCloudSyncErrorMessageService =
    new HuaweiCloudSyncErrorMessageService();
  private huaweiIdentityChangeHandler?: SyncExperienceHuaweiIdentityChangeHandler;

  constructor(syncService: SyncService, huaweiIdentityChangeHandler?: SyncExperienceHuaweiIdentityChangeHandler) {
    this.syncService = syncService;
    this.huaweiIdentityChangeHandler = huaweiIdentityChangeHandler;
  }

  async saveWebdavConfig(params: SyncActivationWebdavSaveParams): Promise<SyncActivationResult> {
    try {
      await this.syncService.initializeAiraSyncSettings();
      if (params.endpoint.trim().length <= 0) {
        return this.failed('webdav', '信息不完整', '请填写 WebDAV 地址。', 'invalid-config');
      }
      if (params.username.trim().length <= 0 || params.password.length <= 0) {
        return this.failed('webdav', '信息不完整', '请填写 WebDAV 用户名和密码。', 'invalid-config');
      }
      const settings = await this.syncService.saveAiraWebdavConfig(
        params.endpoint,
        params.username,
        params.password
      );
      return this.baseResult('saved', 'webdav', '配置已保存', 'WebDAV 配置已保存。', settings);
    } catch (error) {
      return this.failed('webdav', '保存失败', this.stringifyError(error as Error), 'save-failed');
    }
  }

  async signInHuaweiAccountOnly(): Promise<SyncActivationResult> {
    throw new Error('Huawei Account is unavailable.');
  }

  async signInHuaweiSpaceAccountOnly(): Promise<SyncActivationResult> {
    throw new Error('Huawei Account is unavailable.');
  }

  async refreshHuaweiAccountIdentity(): Promise<SyncActivationResult> {
    throw new Error('Huawei Account is unavailable.');
  }

  async clearHuaweiAccountIdentity(): Promise<void> {
    await this.syncService.initializeAiraSyncSettings();
      await this.syncService.clearHuaweiIdentity();
    await this.handleHuaweiIdentityChanged('');
  }

  private baseResult(
    type: SyncActivationResultType,
    provider: SyncActivationProvider,
    title: string,
    message: string,
    settings: AiraSyncSettings | null
  ): SyncActivationResult {
    return {
      type: type,
      provider: provider,
      title: title,
      message: message,
      username: '',
      settings: settings,
      errorCode: ''
    };
  }

  private failed(provider: SyncActivationProvider, title: string, message: string, errorCode: string): SyncActivationResult {
    const result = this.baseResult('failed', provider, title, message, null);
    result.errorCode = errorCode;
    return result;
  }

  private async handleHuaweiIdentityChanged(uid: string): Promise<void> {
    if (this.huaweiIdentityChangeHandler === undefined) {
      return;
    }
    await this.huaweiIdentityChangeHandler(uid);
  }

  private stringifyError(error: Error): string {
    return this.huaweiCloudErrorMessageService.formatForDialog(error);
  }
}
