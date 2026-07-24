import nativeLlm from 'libentry.so';

export interface NativeChatMessage {
  role: 'system' | 'user' | 'assistant';
  content: string;
}

export interface NativeGenerationRequest {
  modelPath: string;
  messages: NativeChatMessage[];
  maxTokens?: number;
}

export interface NativeGenerationResult {
  text: string;
  promptTokenCount: number;
  generatedTokenCount: number;
  elapsedMs: number;
  modelLoadMs: number;
  rssBeforeBytes: number;
  rssAfterBytes: number;
}

export interface RawModelCopyResult {
  copiedBytes: number;
  elapsedMs: number;
  reused: boolean;
}

/**
 * N-API 边界：情境问答的领域和 application 不得导入该类。
 *
 * 所有重 IO 和推理均由 N-API 异步工作线程执行。这里不保存领域上下文，也不
 * 提供预写回答；上层 application 将审核对象和真实对话作为显式输入传入。
 */
export class NativeLlmBridge {
  healthCheck(): string {
    return nativeLlm.healthCheck();
  }

  engineBuildInfo(): string {
    return nativeLlm.engineBuildInfo();
  }

  copyRawFile(sourceFd: number, sourceOffset: number, sourceLength: number, destinationPath: string): Promise<RawModelCopyResult> {
    return nativeLlm.copyRawFile(sourceFd, sourceOffset, sourceLength, destinationPath);
  }

  generate(request: NativeGenerationRequest): Promise<NativeGenerationResult> {
    return nativeLlm.generate(request);
  }
}
