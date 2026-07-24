import { UIAbility } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Driver } from '@kit.TestKit';
import { describe, expect, it } from '@ohos/hypium';
import { LIGHT_SHALLOWS_SCIENCE_RECORDS } from '../../../main/ets/features/knowledge/application/contracts/LightShallowsScienceRecords';
import {
  NativeChatMessage,
  NativeGenerationResult,
  NativeLlmBridge,
  RawModelCopyResult
} from '../../../main/ets/features/contextualqa/infrastructure/inference/napi/NativeLlmBridge';
import { ensureEntryAbility } from './support/EntryAbilityReadiness';

const DOMAIN: number = 0x0000;
const TAG: string = 'DeepSeaF050Generation';
const OBJECT_ID: string = 'species.carcharhinus-perezi';
const MODEL_RAWFILE_PATH: string = 'g1/assets/models/qwen2.5-0.5b-instruct-q4_k_m.gguf';
const MODEL_FILE_NAME: string = 'deepsea-f050-qwen2.5-0.5b-instruct-q4_k_m.gguf';
const MODEL_BYTES: number = 491400032;

interface RecordedTurn {
  question: string;
  answer: NativeGenerationResult;
}

function contextualSystemInstruction(): string {
  const record = LIGHT_SHALLOWS_SCIENCE_RECORDS.records[0];
  return [
    '你是“深境”观察卡内的离线情境问答助手。请用自然、直接的中文回答，保持在当前观察对象和所在生态环境内。',
    '不要假装正在联网、不要编造观察记录；不确定的细节请明确说明。这个画面是策展式生态，不代表真实地点的即时生物数量。',
    `当前对象稳定 ID：${record.contentId}；名称：加勒比礁鲨；学名：${record.scientificName}。`,
    `所在环境：光之浅海 · 珊瑚礁边缘。已审核事实：${record.typicalDepth}。`,
    `资料边界：${record.editorialContext}`,
    '每次只用一至两句简洁中文完成回答，先给结论，必须以中文句号“。”结束；不要补充未给出的数字、地点或观察记录。'
  ].join('\n');
}

async function copyPackagedModel(ability: UIAbility, bridge: NativeLlmBridge): Promise<RawModelCopyResult> {
  const descriptor = await ability.context.resourceManager.getRawFd(MODEL_RAWFILE_PATH);
  const destinationPath: string = `${ability.context.filesDir}/${MODEL_FILE_NAME}`;
  try {
    return await bridge.copyRawFile(descriptor.fd, descriptor.offset, descriptor.length, destinationPath);
  } finally {
    await ability.context.resourceManager.closeRawFd(MODEL_RAWFILE_PATH);
  }
}

function appendTurn(messages: NativeChatMessage[], role: 'user' | 'assistant', content: string): void {
  messages.push({ role, content });
}

function logModelCopy(copy: RawModelCopyResult): void {
  hilog.info(
    DOMAIN,
    TAG,
    '%{public}s',
    `DEEPSEA_F050_MODEL_COPY object=${OBJECT_ID} rawfile=${MODEL_RAWFILE_PATH} bytes=${copy.copiedBytes} ` +
      `elapsedMs=${copy.elapsedMs} reused=${copy.reused}`
  );
}

function logGeneratedTurn(
  turn: number,
  contextMessageCount: number,
  question: string,
  answer: NativeGenerationResult
): void {
  const answerChars: number = answer.text.trim().length;
  hilog.info(
    DOMAIN,
    TAG,
    '%{public}s',
    `DEEPSEA_F050_GENERATION_TURN object=${OBJECT_ID} turn=${turn} contextMessages=${contextMessageCount} ` +
      `answerChars=${answerChars} promptTokens=${answer.promptTokenCount} ` +
      `generatedTokens=${answer.generatedTokenCount} elapsedMs=${answer.elapsedMs} ` +
      `modelLoadMs=${answer.modelLoadMs} rssBeforeBytes=${answer.rssBeforeBytes} ` +
      `rssAfterBytes=${answer.rssAfterBytes} failure=none`
  );
  // 这是供人工复核语义与失败原因的原始结果；机器门禁只依赖上面的紧凑、
  // 不会被长文本截断的标记。回答来自刚刚的 native Promise，未写入预设答案。
  hilog.info(DOMAIN, TAG, 'DEEPSEA_F050_GENERATION_DETAIL %{public}s', JSON.stringify({
    objectId: OBJECT_ID,
    turn,
    contextMessageCount,
    question,
    answer: answer.text,
    promptTokenCount: answer.promptTokenCount,
    generatedTokenCount: answer.generatedTokenCount,
    elapsedMs: answer.elapsedMs,
    modelLoadMs: answer.modelLoadMs,
    rssBeforeBytes: answer.rssBeforeBytes,
    rssAfterBytes: answer.rssAfterBytes,
    failure: 'none'
  }));
}

/**
 * AC-01 的真实执行 seam：模型、问题和回复都留在受签名 HAP 的沙箱内。问题是
 * 固定的验收输入，但回答只可能来自本地推理结果；没有任何静态答案或网络回退。
 */
export default function f050OfflineContextualQaTest() {
  describe('DeepSeaF050OfflineContextualQaTest', () => {
    it('copies the verified GGUF and generates a contextual Chinese answer with two follow-ups', 480000,
      async (done: Function) => {
        const driver = Driver.create();
        const ability: UIAbility = await ensureEntryAbility(driver, 15000);
        const bridge = new NativeLlmBridge();
        const copyResult = await copyPackagedModel(ability, bridge);
        expect(copyResult.copiedBytes).assertEqual(MODEL_BYTES);
        expect(copyResult.elapsedMs >= 0).assertTrue();
        logModelCopy(copyResult);

        const modelPath: string = `${ability.context.filesDir}/${MODEL_FILE_NAME}`;
        const messages: NativeChatMessage[] = [
          { role: 'system', content: contextualSystemInstruction() }
        ];
        const turns: RecordedTurn[] = [];
        const questions: string[] = [
          '在光之浅海的珊瑚礁边缘看到这条加勒比礁鲨时，它为什么可能沿边缘巡游，而不是一直贴在珊瑚里？',
          '它通常会在多深的海水中活动？这个策展画面能不能当成那里真实生物数量的记录？',
          '它看起来尾巴摆动得很平稳，这种游泳方式为什么适合在礁缘持续移动？'
        ];
        // The gate validates three real answers and their accumulated context,
        // not essay length. These bounds leave each Chinese response readable
        // while keeping the physical-device spike inside its explicit deadline.
        const tokenBudgets: number[] = [48, 40, 40];

        for (let index = 0; index < questions.length; index += 1) {
          appendTurn(messages, 'user', questions[index]);
          const answer = await bridge.generate({
            modelPath,
            messages,
            maxTokens: tokenBudgets[index]
          });
          const normalizedAnswer: string = answer.text.trim();
          expect(normalizedAnswer.length >= 12).assertTrue();
          expect(normalizedAnswer.endsWith('。')).assertTrue();
          expect(answer.generatedTokenCount > 0).assertTrue();
          expect(answer.promptTokenCount > 0).assertTrue();
          expect(answer.elapsedMs >= 0).assertTrue();
          expect(answer.modelLoadMs >= 0).assertTrue();
          const contextMessageCount: number = messages.length;
          logGeneratedTurn(index + 1, contextMessageCount, questions[index], answer);
          appendTurn(messages, 'assistant', answer.text);
          turns.push({ question: questions[index], answer });
        }

        // 同一进程内只有第一轮应该发生实际模型装载；后两轮必须带着前序真实
        // 回复进入更长的 prompt，避免把三个独立的固定问答误当作追问链路。
        expect(turns[0].answer.modelLoadMs > 0).assertTrue();
        expect(turns[1].answer.promptTokenCount > turns[0].answer.promptTokenCount).assertTrue();
        expect(turns[2].answer.promptTokenCount > turns[1].answer.promptTokenCount).assertTrue();
        done();
      });
  });
}
