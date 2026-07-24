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

export interface NativeLlmModule {
  healthCheck(): string;
  engineBuildInfo(): string;
  copyRawFile(sourceFd: number, sourceOffset: number, sourceLength: number, destinationPath: string): Promise<RawModelCopyResult>;
  generate(request: NativeGenerationRequest): Promise<NativeGenerationResult>;
}

declare const nativeLlm: NativeLlmModule;
export default nativeLlm;
