import { textProcessing } from '@kit.NaturalLanguageKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { describe, expect, it } from '@ohos/hypium';

const DOMAIN: number = 0x0000;
const TAG: string = 'DeepSeaF050';

/**
 * F-050 的第一轮不是问答实现：它只在目标设备上记录公开系统 API 的真实边界。
 * 文字不会交给网络，且不生成任何预写答案；后续只有真正的本地模型/公开系统
 * 生成接口能通过 AC-01。
 */
export default function f050PlatformCapabilityTest() {
  describe('DeepSeaF050PlatformCapabilityTest', () => {
    it('records the public on-device language and local-LLM capability boundary', 0, async (done: Function) => {
      const startedAt: number = Date.now();
      const naturalLanguage: boolean = canIUse('SystemCapability.AI.NaturalLanguage.TextProcessing');
      const localChatModel: boolean = canIUse('SystemCapability.DataAugmentation.LocalChatModel');
      const cannLlmEngine: boolean = canIUse('SystemCapability.AI.CANN.LLMEngine');
      const generateAiLlm: boolean = canIUse('SystemCapability.AI.GenerateAI.LLM');
      let initialized: boolean = false;
      let questionSegments: number = 0;
      let firstFollowupSegments: number = 0;
      let secondFollowupSegments: number = 0;
      let failure: string = 'none';

      try {
        if (!naturalLanguage) {
          failure = 'text-processing-unavailable';
        } else {
          initialized = await textProcessing.init();
          if (!initialized) {
            failure = 'text-processing-init-failed';
          } else {
            // 三个不同措辞只作为未预写中文输入样本，不对它们提供静态回答。
            questionSegments = (await textProcessing.getWordSegment(
              '加勒比礁鲨为什么会在珊瑚礁边缘巡游，而不是一直停在礁石里？'
            )).length;
            firstFollowupSegments = (await textProcessing.getWordSegment(
              '它一般在多深的海水里活动？'
            )).length;
            secondFollowupSegments = (await textProcessing.getWordSegment(
              '这和它的身体特征有什么关系？'
            )).length;
          }
        }
      } catch (_error) {
        failure = 'text-processing-request-failed';
      } finally {
        if (initialized) {
          try {
            await textProcessing.release();
          } catch (_error) {
            failure = failure === 'none' ? 'text-processing-release-failed' : failure;
          }
        }
      }

      const elapsedMs: number = Date.now() - startedAt;
      hilog.info(DOMAIN, TAG, 'DEEPSEA_F050_PLATFORM_PROBE %{public}s', JSON.stringify({
        naturalLanguage,
        localChatModel,
        cannLlmEngine,
        generateAiLlm,
        initialized,
        questionSegments,
        firstFollowupSegments,
        secondFollowupSegments,
        elapsedMs,
        failure
      }));

      // 这一测试即使系统 NLP 不可用也必须完整记录真实失败，不能让一次探针
      // 把其他既有功能验收全部变红；F-050 的 verifier 会据日志单独判读。
      expect(elapsedMs >= 0).assertTrue();
      done();
    });
  });
}
