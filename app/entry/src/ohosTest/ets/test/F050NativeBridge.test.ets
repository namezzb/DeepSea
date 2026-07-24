import { hilog } from '@kit.PerformanceAnalysisKit';
import { describe, expect, it } from '@ohos/hypium';
import { NativeLlmBridge } from '../../../main/ets/features/contextualqa/infrastructure/inference/napi/NativeLlmBridge';

const DOMAIN: number = 0x0000;
const TAG: string = 'DeepSeaF050Native';

/**
 * 这是 F-050 的执行路径门槛，不是模型生成的替代品：它只证明 N-API 原生模块
 * 已随签名 HAP 安装并可由 ArkTS 在设备沙箱内加载。
 */
export default function f050NativeBridgeTest() {
  describe('DeepSeaF050NativeBridgeTest', () => {
    it('loads the signed native bridge inside the application sandbox', 0, (done: Function) => {
      const bridge: NativeLlmBridge = new NativeLlmBridge();
      const status: string = bridge.healthCheck();
      const engineBuildInfo: string = bridge.engineBuildInfo();
      hilog.info(DOMAIN, TAG, 'DEEPSEA_F050_NATIVE_BRIDGE %{public}s', JSON.stringify({
        status,
        engineBuildInfoLength: engineBuildInfo.length
      }));
      expect(status).assertEqual('deepsea-native-llm-bridge-ready');
      expect(engineBuildInfo.length > 0).assertTrue();
      done();
    });
  });
}
