#include <napi/native_api.h>
#include <llama.h>

#include <algorithm>
#include <chrono>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <fcntl.h>
#include <limits>
#include <mutex>
#include <string>
#include <sys/stat.h>
#include <sys/types.h>
#include <unistd.h>
#include <utility>
#include <vector>

namespace {

constexpr const char *BRIDGE_STATUS = "deepsea-native-llm-bridge-ready";
constexpr size_t COPY_CHUNK_BYTES = 1024 * 1024;
constexpr uint32_t MAX_CHAT_MESSAGES = 8;
constexpr uint32_t MAX_MESSAGE_BYTES = 12000;
constexpr uint32_t DEFAULT_MAX_TOKENS = 96;
constexpr uint32_t MAX_GENERATED_TOKENS = 192;
constexpr uint32_t MIN_CONTEXT_TOKENS = 1024;
constexpr uint32_t MAX_CONTEXT_TOKENS = 2048;
constexpr uint32_t NATIVE_THREADS = 4;

using SteadyClock = std::chrono::steady_clock;

struct ChatMessage {
    std::string role;
    std::string content;
};

struct CopyRawFileTask {
    napi_async_work work = nullptr;
    napi_deferred deferred = nullptr;
    int sourceFd = -1;
    int64_t sourceOffset = 0;
    int64_t sourceLength = 0;
    std::string destinationPath;
    int64_t copiedBytes = 0;
    int64_t elapsedMs = 0;
    bool reused = false;
    std::string error;
};

struct GenerationTask {
    napi_async_work work = nullptr;
    napi_deferred deferred = nullptr;
    std::string modelPath;
    std::vector<ChatMessage> messages;
    uint32_t maxTokens = DEFAULT_MAX_TOKENS;
    std::string text;
    int32_t promptTokenCount = 0;
    int32_t generatedTokenCount = 0;
    int64_t elapsedMs = 0;
    int64_t modelLoadMs = 0;
    int64_t rssBeforeBytes = 0;
    int64_t rssAfterBytes = 0;
    std::string error;
};

std::once_flag backendInitOnce;
std::mutex modelMutex;
llama_model *loadedModel = nullptr;
std::string loadedModelPath;
llama_context *cachedConversationContext = nullptr;
std::string cachedConversationModelPath;
std::vector<llama_token> cachedConversationTokens;

int64_t ElapsedMs(const SteadyClock::time_point &startedAt) {
    return std::chrono::duration_cast<std::chrono::milliseconds>(SteadyClock::now() - startedAt).count();
}

void ResetCachedConversation() {
    if (cachedConversationContext != nullptr) {
        llama_free(cachedConversationContext);
        cachedConversationContext = nullptr;
    }
    cachedConversationModelPath.clear();
    cachedConversationTokens.clear();
}

std::string ErrnoMessage(const std::string &prefix) {
    return prefix + ": " + std::strerror(errno);
}

bool CreateString(napi_env env, const std::string &value, napi_value *result) {
    return napi_create_string_utf8(env, value.c_str(), value.size(), result) == napi_ok;
}

bool ReadString(napi_env env, napi_value value, std::string *result) {
    size_t length = 0;
    if (napi_get_value_string_utf8(env, value, nullptr, 0, &length) != napi_ok) {
        return false;
    }
    std::vector<char> buffer(length + 1, '\0');
    size_t copied = 0;
    if (napi_get_value_string_utf8(env, value, buffer.data(), buffer.size(), &copied) != napi_ok) {
        return false;
    }
    result->assign(buffer.data(), copied);
    return true;
}

bool ReadNamedString(napi_env env, napi_value object, const char *name, std::string *result) {
    napi_value value = nullptr;
    return napi_get_named_property(env, object, name, &value) == napi_ok && ReadString(env, value, result);
}

bool ReadNamedUint32(napi_env env, napi_value object, const char *name, uint32_t *result) {
    napi_value value = nullptr;
    return napi_get_named_property(env, object, name, &value) == napi_ok &&
        napi_get_value_uint32(env, value, result) == napi_ok;
}

void RejectPromise(napi_env env, napi_deferred deferred, const std::string &message) {
    napi_value messageValue = nullptr;
    napi_value errorValue = nullptr;
    if (!CreateString(env, message, &messageValue) ||
        napi_create_error(env, nullptr, messageValue, &errorValue) != napi_ok) {
        return;
    }
    (void)napi_reject_deferred(env, deferred, errorValue);
}

bool SetInt64Property(napi_env env, napi_value object, const char *name, int64_t value) {
    napi_value propertyValue = nullptr;
    return napi_create_double(env, static_cast<double>(value), &propertyValue) == napi_ok &&
        napi_set_named_property(env, object, name, propertyValue) == napi_ok;
}

bool SetInt32Property(napi_env env, napi_value object, const char *name, int32_t value) {
    napi_value propertyValue = nullptr;
    return napi_create_int32(env, value, &propertyValue) == napi_ok &&
        napi_set_named_property(env, object, name, propertyValue) == napi_ok;
}

bool SetBoolProperty(napi_env env, napi_value object, const char *name, bool value) {
    napi_value propertyValue = nullptr;
    return napi_get_boolean(env, value, &propertyValue) == napi_ok &&
        napi_set_named_property(env, object, name, propertyValue) == napi_ok;
}

bool SetStringProperty(napi_env env, napi_value object, const char *name, const std::string &value) {
    napi_value propertyValue = nullptr;
    return CreateString(env, value, &propertyValue) &&
        napi_set_named_property(env, object, name, propertyValue) == napi_ok;
}

int64_t ReadResidentSetBytes() {
    FILE *statusFile = std::fopen("/proc/self/status", "r");
    if (statusFile == nullptr) {
        return 0;
    }

    char line[256] = {0};
    int64_t result = 0;
    while (std::fgets(line, sizeof(line), statusFile) != nullptr) {
        long long kb = 0;
        if (std::sscanf(line, "VmRSS: %lld kB", &kb) == 1 && kb >= 0) {
            result = static_cast<int64_t>(kb) * 1024;
            break;
        }
    }
    std::fclose(statusFile);
    return result;
}

bool IsAllowedRole(const std::string &role) {
    return role == "system" || role == "user" || role == "assistant";
}

bool ParseGenerationRequest(napi_env env, napi_value value, GenerationTask *task, std::string *error) {
    napi_valuetype type = napi_undefined;
    if (napi_typeof(env, value, &type) != napi_ok || type != napi_object) {
        *error = "generate expects an object request";
        return false;
    }
    if (!ReadNamedString(env, value, "modelPath", &task->modelPath) || task->modelPath.empty()) {
        *error = "generate requires a non-empty modelPath";
        return false;
    }

    napi_value messagesValue = nullptr;
    bool isArray = false;
    if (napi_get_named_property(env, value, "messages", &messagesValue) != napi_ok ||
        napi_is_array(env, messagesValue, &isArray) != napi_ok || !isArray) {
        *error = "generate requires a messages array";
        return false;
    }
    uint32_t messageCount = 0;
    if (napi_get_array_length(env, messagesValue, &messageCount) != napi_ok || messageCount == 0 ||
        messageCount > MAX_CHAT_MESSAGES) {
        *error = "generate messages must contain 1 to 8 items";
        return false;
    }
    task->messages.reserve(messageCount);
    for (uint32_t index = 0; index < messageCount; index += 1) {
        napi_value messageValue = nullptr;
        napi_valuetype messageType = napi_undefined;
        if (napi_get_element(env, messagesValue, index, &messageValue) != napi_ok ||
            napi_typeof(env, messageValue, &messageType) != napi_ok || messageType != napi_object) {
            *error = "each generate message must be an object";
            return false;
        }
        ChatMessage message;
        if (!ReadNamedString(env, messageValue, "role", &message.role) || !IsAllowedRole(message.role) ||
            !ReadNamedString(env, messageValue, "content", &message.content) || message.content.empty() ||
            message.content.size() > MAX_MESSAGE_BYTES) {
            *error = "each generate message requires a supported role and non-empty bounded content";
            return false;
        }
        task->messages.push_back(std::move(message));
    }

    bool hasMaxTokens = false;
    if (napi_has_named_property(env, value, "maxTokens", &hasMaxTokens) != napi_ok) {
        *error = "unable to inspect generate maxTokens";
        return false;
    }
    if (hasMaxTokens && (!ReadNamedUint32(env, value, "maxTokens", &task->maxTokens) ||
        task->maxTokens == 0 || task->maxTokens > MAX_GENERATED_TOKENS)) {
        *error = "generate maxTokens must be between 1 and 192";
        return false;
    }
    return true;
}

bool ParseCopyRawFileRequest(napi_env env, napi_callback_info info, CopyRawFileTask *task, std::string *error) {
    size_t argc = 4;
    napi_value argv[4] = {nullptr, nullptr, nullptr, nullptr};
    if (napi_get_cb_info(env, info, &argc, argv, nullptr, nullptr) != napi_ok || argc != 4) {
        *error = "copyRawFile expects sourceFd, sourceOffset, sourceLength, destinationPath";
        return false;
    }
    int32_t sourceFd = -1;
    if (napi_get_value_int32(env, argv[0], &sourceFd) != napi_ok ||
        napi_get_value_int64(env, argv[1], &task->sourceOffset) != napi_ok ||
        napi_get_value_int64(env, argv[2], &task->sourceLength) != napi_ok ||
        !ReadString(env, argv[3], &task->destinationPath)) {
        *error = "copyRawFile arguments have invalid types";
        return false;
    }
    if (sourceFd < 0 || task->sourceOffset < 0 || task->sourceLength <= 0 || task->destinationPath.empty() ||
        task->destinationPath.find("..") != std::string::npos) {
        *error = "copyRawFile arguments are outside the application resource boundary";
        return false;
    }
    task->sourceFd = sourceFd;
    return true;
}

void ExecuteCopyRawFile(napi_env, void *data) {
    auto *task = static_cast<CopyRawFileTask *>(data);
    const SteadyClock::time_point startedAt = SteadyClock::now();
    const std::string temporaryPath = task->destinationPath + ".part";

    struct stat existingFile {};
    if (stat(task->destinationPath.c_str(), &existingFile) == 0) {
        if (existingFile.st_size == task->sourceLength) {
            task->reused = true;
            task->copiedBytes = task->sourceLength;
            task->elapsedMs = ElapsedMs(startedAt);
            return;
        }
    } else if (errno != ENOENT) {
        task->error = ErrnoMessage("unable to inspect existing model file");
        task->elapsedMs = ElapsedMs(startedAt);
        return;
    }

    int destinationFd = open(temporaryPath.c_str(), O_WRONLY | O_CREAT | O_TRUNC, 0600);
    if (destinationFd < 0) {
        task->error = ErrnoMessage("unable to create model copy");
        task->elapsedMs = ElapsedMs(startedAt);
        return;
    }

    std::vector<char> buffer(COPY_CHUNK_BYTES);
    int64_t copied = 0;
    while (copied < task->sourceLength) {
        const int64_t remaining = task->sourceLength - copied;
        const size_t chunkSize = static_cast<size_t>(std::min<int64_t>(remaining, static_cast<int64_t>(buffer.size())));
        const int64_t readOffset = task->sourceOffset + copied;
        const ssize_t bytesRead = pread(task->sourceFd, buffer.data(), chunkSize, static_cast<off_t>(readOffset));
        if (bytesRead <= 0) {
            task->error = bytesRead == 0 ? "model rawfile ended before the advertised length" :
                ErrnoMessage("unable to read packaged model");
            break;
        }
        ssize_t bytesWritten = 0;
        while (bytesWritten < bytesRead) {
            const ssize_t written = write(destinationFd, buffer.data() + bytesWritten,
                static_cast<size_t>(bytesRead - bytesWritten));
            if (written <= 0) {
                task->error = ErrnoMessage("unable to write model copy");
                break;
            }
            bytesWritten += written;
        }
        if (!task->error.empty()) {
            break;
        }
        copied += bytesRead;
    }

    if (task->error.empty() && fsync(destinationFd) != 0) {
        task->error = ErrnoMessage("unable to persist model copy");
    }
    if (close(destinationFd) != 0 && task->error.empty()) {
        task->error = ErrnoMessage("unable to close model copy");
    }
    if (task->error.empty() && rename(temporaryPath.c_str(), task->destinationPath.c_str()) != 0) {
        task->error = ErrnoMessage("unable to finalize model copy");
    }
    if (!task->error.empty()) {
        (void)unlink(temporaryPath.c_str());
    } else {
        task->copiedBytes = copied;
    }
    task->elapsedMs = ElapsedMs(startedAt);
}

bool CreateCopyResult(napi_env env, const CopyRawFileTask &task, napi_value *result) {
    return napi_create_object(env, result) == napi_ok &&
        SetInt64Property(env, *result, "copiedBytes", task.copiedBytes) &&
        SetInt64Property(env, *result, "elapsedMs", task.elapsedMs) &&
        SetBoolProperty(env, *result, "reused", task.reused);
}

void CompleteCopyRawFile(napi_env env, napi_status status, void *data) {
    auto *task = static_cast<CopyRawFileTask *>(data);
    if (status != napi_ok && task->error.empty()) {
        task->error = "copyRawFile background work was cancelled";
    }
    napi_value result = nullptr;
    if (task->error.empty() && CreateCopyResult(env, *task, &result)) {
        (void)napi_resolve_deferred(env, task->deferred, result);
    } else {
        RejectPromise(env, task->deferred, task->error.empty() ? "unable to create copyRawFile result" : task->error);
    }
    (void)napi_delete_async_work(env, task->work);
    delete task;
}

bool EnsureModelLoaded(const std::string &modelPath, int64_t *modelLoadMs, std::string *error) {
    std::call_once(backendInitOnce, []() { llama_backend_init(); });
    if (loadedModel != nullptr && loadedModelPath == modelPath) {
        *modelLoadMs = 0;
        return true;
    }

    const SteadyClock::time_point loadStartedAt = SteadyClock::now();
    llama_model_params modelParams = llama_model_default_params();
    modelParams.n_gpu_layers = 0;
    llama_model *nextModel = llama_model_load_from_file(modelPath.c_str(), modelParams);
    *modelLoadMs = ElapsedMs(loadStartedAt);
    if (nextModel == nullptr) {
        *error = "llama.cpp could not load the copied GGUF model";
        return false;
    }
    ResetCachedConversation();
    if (loadedModel != nullptr) {
        llama_model_free(loadedModel);
    }
    loadedModel = nextModel;
    loadedModelPath = modelPath;
    return true;
}

class SamplerHandle {
public:
    explicit SamplerHandle(llama_sampler *value) : value_(value) {}
    ~SamplerHandle() {
        if (value_ != nullptr) {
            llama_sampler_free(value_);
        }
    }
    llama_sampler *get() const { return value_; }

private:
    llama_sampler *value_;
};

void ExecuteGeneration(napi_env, void *data) {
    auto *task = static_cast<GenerationTask *>(data);
    const SteadyClock::time_point startedAt = SteadyClock::now();
    task->rssBeforeBytes = ReadResidentSetBytes();

    try {
        std::lock_guard<std::mutex> lock(modelMutex);
        if (!EnsureModelLoaded(task->modelPath, &task->modelLoadMs, &task->error)) {
            task->elapsedMs = ElapsedMs(startedAt);
            task->rssAfterBytes = ReadResidentSetBytes();
            return;
        }

        const llama_vocab *vocab = llama_model_get_vocab(loadedModel);
        const char *chatTemplate = llama_model_chat_template(loadedModel, nullptr);
        if (vocab == nullptr || chatTemplate == nullptr) {
            task->error = "GGUF model does not expose a usable vocabulary or chat template";
            task->elapsedMs = ElapsedMs(startedAt);
            task->rssAfterBytes = ReadResidentSetBytes();
            return;
        }

        std::vector<llama_chat_message> chatMessages;
        chatMessages.reserve(task->messages.size());
        for (const ChatMessage &message : task->messages) {
            chatMessages.push_back({message.role.c_str(), message.content.c_str()});
        }
        int32_t formattedLength = llama_chat_apply_template(chatTemplate, chatMessages.data(), chatMessages.size(), true,
            nullptr, 0);
        if (formattedLength <= 0) {
            task->error = "llama.cpp could not apply the GGUF chat template";
            task->elapsedMs = ElapsedMs(startedAt);
            task->rssAfterBytes = ReadResidentSetBytes();
            return;
        }
        std::vector<char> formattedPrompt(static_cast<size_t>(formattedLength) + 1, '\0');
        int32_t actualLength = llama_chat_apply_template(chatTemplate, chatMessages.data(), chatMessages.size(), true,
            formattedPrompt.data(), static_cast<int32_t>(formattedPrompt.size()));
        if (actualLength > static_cast<int32_t>(formattedPrompt.size())) {
            formattedPrompt.assign(static_cast<size_t>(actualLength) + 1, '\0');
            actualLength = llama_chat_apply_template(chatTemplate, chatMessages.data(), chatMessages.size(), true,
                formattedPrompt.data(), static_cast<int32_t>(formattedPrompt.size()));
        }
        if (actualLength <= 0) {
            task->error = "llama.cpp could not format the chat prompt";
            task->elapsedMs = ElapsedMs(startedAt);
            task->rssAfterBytes = ReadResidentSetBytes();
            return;
        }
        const std::string prompt(formattedPrompt.data(), static_cast<size_t>(actualLength));

        int32_t tokenCount = llama_tokenize(vocab, prompt.c_str(), static_cast<int32_t>(prompt.size()), nullptr, 0,
            true, true);
        if (tokenCount == std::numeric_limits<int32_t>::min()) {
            task->error = "llama.cpp prompt token count overflowed";
            task->elapsedMs = ElapsedMs(startedAt);
            task->rssAfterBytes = ReadResidentSetBytes();
            return;
        }
        if (tokenCount < 0) {
            tokenCount = -tokenCount;
        }
        if (tokenCount <= 0) {
            task->error = "llama.cpp produced no prompt tokens";
            task->elapsedMs = ElapsedMs(startedAt);
            task->rssAfterBytes = ReadResidentSetBytes();
            return;
        }
        task->promptTokenCount = tokenCount;
        const uint64_t requiredContext = static_cast<uint64_t>(tokenCount) + task->maxTokens + 32;
        if (requiredContext > MAX_CONTEXT_TOKENS) {
            task->error = "contextual QA prompt exceeds the F-050 bounded context window";
            task->elapsedMs = ElapsedMs(startedAt);
            task->rssAfterBytes = ReadResidentSetBytes();
            return;
        }

        std::vector<llama_token> promptTokens(static_cast<size_t>(tokenCount));
        if (llama_tokenize(vocab, prompt.c_str(), static_cast<int32_t>(prompt.size()), promptTokens.data(), tokenCount,
            true, true) < 0) {
            task->error = "llama.cpp could not tokenize the chat prompt";
            task->elapsedMs = ElapsedMs(startedAt);
            task->rssAfterBytes = ReadResidentSetBytes();
            return;
        }

        const size_t cachedTokenCount = cachedConversationTokens.size();
        const bool canReuseConversation = cachedConversationContext != nullptr &&
            cachedConversationModelPath == task->modelPath && cachedTokenCount < promptTokens.size() &&
            std::equal(cachedConversationTokens.begin(), cachedConversationTokens.end(), promptTokens.begin());
        size_t decodeOffset = 0;
        if (canReuseConversation) {
            decodeOffset = cachedTokenCount;
        } else {
            ResetCachedConversation();
            llama_context_params contextParams = llama_context_default_params();
            contextParams.n_ctx = std::max<uint32_t>(MIN_CONTEXT_TOKENS, MAX_CONTEXT_TOKENS);
            contextParams.n_batch = contextParams.n_ctx;
            contextParams.n_ubatch = std::min<uint32_t>(512, contextParams.n_ctx);
            cachedConversationContext = llama_init_from_model(loadedModel, contextParams);
            if (cachedConversationContext == nullptr) {
                task->error = "llama.cpp could not allocate a contextual QA inference context";
                task->elapsedMs = ElapsedMs(startedAt);
                task->rssAfterBytes = ReadResidentSetBytes();
                return;
            }
            cachedConversationModelPath = task->modelPath;
            llama_set_n_threads(cachedConversationContext, NATIVE_THREADS, NATIVE_THREADS);
        }

        SamplerHandle sampler(llama_sampler_chain_init(llama_sampler_chain_default_params()));
        if (sampler.get() == nullptr) {
            task->error = "llama.cpp could not create a sampler";
            task->elapsedMs = ElapsedMs(startedAt);
            task->rssAfterBytes = ReadResidentSetBytes();
            return;
        }
        llama_sampler_chain_add(sampler.get(), llama_sampler_init_min_p(0.05F, 1));
        llama_sampler_chain_add(sampler.get(), llama_sampler_init_temp(0.6F));
        llama_sampler_chain_add(sampler.get(), llama_sampler_init_dist(LLAMA_DEFAULT_SEED));

        llama_batch batch = llama_batch_get_one(promptTokens.data() + decodeOffset,
            static_cast<int32_t>(promptTokens.size() - decodeOffset));
        if (llama_decode(cachedConversationContext, batch) != 0) {
            task->error = "llama.cpp could not decode the contextual QA prompt";
            ResetCachedConversation();
            task->elapsedMs = ElapsedMs(startedAt);
            task->rssAfterBytes = ReadResidentSetBytes();
            return;
        }
        if (canReuseConversation) {
            cachedConversationTokens.insert(cachedConversationTokens.end(), promptTokens.begin() + decodeOffset,
                promptTokens.end());
        } else {
            cachedConversationTokens = promptTokens;
        }

        for (uint32_t generated = 0; generated < task->maxTokens; generated += 1) {
            llama_token token = llama_sampler_sample(sampler.get(), cachedConversationContext, -1);
            if (llama_vocab_is_eog(vocab, token)) {
                break;
            }
            char pieceBuffer[256] = {0};
            int32_t pieceLength = llama_token_to_piece(vocab, token, pieceBuffer, sizeof(pieceBuffer), 0, true);
            if (pieceLength < 0) {
                std::vector<char> largerBuffer(static_cast<size_t>(-pieceLength));
                pieceLength = llama_token_to_piece(vocab, token, largerBuffer.data(),
                    static_cast<int32_t>(largerBuffer.size()), 0, true);
                if (pieceLength < 0) {
                    task->error = "llama.cpp could not decode a generated token";
                    break;
                }
                task->text.append(largerBuffer.data(), static_cast<size_t>(pieceLength));
            } else {
                task->text.append(pieceBuffer, static_cast<size_t>(pieceLength));
            }
            task->generatedTokenCount += 1;
            llama_sampler_accept(sampler.get(), token);
            cachedConversationTokens.push_back(token);
            batch = llama_batch_get_one(&token, 1);
            if (llama_decode(cachedConversationContext, batch) != 0) {
                task->error = "llama.cpp could not decode a generated token";
                ResetCachedConversation();
                break;
            }
        }
        if (task->error.empty() && task->text.empty()) {
            task->error = "llama.cpp returned an empty answer";
        }
    } catch (const std::exception &exception) {
        task->error = std::string("native contextual QA failed: ") + exception.what();
    } catch (...) {
        task->error = "native contextual QA failed with an unknown error";
    }
    task->elapsedMs = ElapsedMs(startedAt);
    task->rssAfterBytes = ReadResidentSetBytes();
}

bool CreateGenerationResult(napi_env env, const GenerationTask &task, napi_value *result) {
    return napi_create_object(env, result) == napi_ok &&
        SetStringProperty(env, *result, "text", task.text) &&
        SetInt32Property(env, *result, "promptTokenCount", task.promptTokenCount) &&
        SetInt32Property(env, *result, "generatedTokenCount", task.generatedTokenCount) &&
        SetInt64Property(env, *result, "elapsedMs", task.elapsedMs) &&
        SetInt64Property(env, *result, "modelLoadMs", task.modelLoadMs) &&
        SetInt64Property(env, *result, "rssBeforeBytes", task.rssBeforeBytes) &&
        SetInt64Property(env, *result, "rssAfterBytes", task.rssAfterBytes);
}

void CompleteGeneration(napi_env env, napi_status status, void *data) {
    auto *task = static_cast<GenerationTask *>(data);
    if (status != napi_ok && task->error.empty()) {
        task->error = "generate background work was cancelled";
    }
    napi_value result = nullptr;
    if (task->error.empty() && CreateGenerationResult(env, *task, &result)) {
        (void)napi_resolve_deferred(env, task->deferred, result);
    } else {
        RejectPromise(env, task->deferred, task->error.empty() ? "unable to create generate result" : task->error);
    }
    (void)napi_delete_async_work(env, task->work);
    delete task;
}

template<typename Task>
napi_value QueuePromise(napi_env env, Task *task, const char *operationName, napi_async_execute_callback execute,
    napi_async_complete_callback complete) {
    napi_value promise = nullptr;
    if (napi_create_promise(env, &task->deferred, &promise) != napi_ok) {
        delete task;
        napi_throw_error(env, nullptr, "unable to create native async promise");
        return nullptr;
    }
    napi_value asyncName = nullptr;
    if (!CreateString(env, operationName, &asyncName) ||
        napi_create_async_work(env, nullptr, asyncName, execute, complete, task, &task->work) != napi_ok) {
        delete task;
        napi_throw_error(env, nullptr, "unable to create native async work");
        return nullptr;
    }
    if (napi_queue_async_work(env, task->work) != napi_ok) {
        (void)napi_delete_async_work(env, task->work);
        delete task;
        napi_throw_error(env, nullptr, "unable to queue native async work");
        return nullptr;
    }
    return promise;
}

napi_value HealthCheck(napi_env env, napi_callback_info info) {
    (void)info;
    napi_value result = nullptr;
    if (napi_create_string_utf8(env, BRIDGE_STATUS, NAPI_AUTO_LENGTH, &result) != napi_ok) {
        return nullptr;
    }
    return result;
}

napi_value EngineBuildInfo(napi_env env, napi_callback_info info) {
    (void)info;
    const char *systemInfo = llama_print_system_info();
    if (systemInfo == nullptr) {
        return nullptr;
    }
    napi_value result = nullptr;
    if (napi_create_string_utf8(env, systemInfo, NAPI_AUTO_LENGTH, &result) != napi_ok) {
        return nullptr;
    }
    return result;
}

napi_value CopyRawFile(napi_env env, napi_callback_info info) {
    auto *task = new CopyRawFileTask();
    std::string error;
    if (!ParseCopyRawFileRequest(env, info, task, &error)) {
        delete task;
        napi_throw_type_error(env, nullptr, error.c_str());
        return nullptr;
    }
    return QueuePromise(env, task, "DeepSeaCopyRawFile", ExecuteCopyRawFile, CompleteCopyRawFile);
}

napi_value Generate(napi_env env, napi_callback_info info) {
    size_t argc = 1;
    napi_value argv[1] = {nullptr};
    if (napi_get_cb_info(env, info, &argc, argv, nullptr, nullptr) != napi_ok || argc != 1) {
        napi_throw_type_error(env, nullptr, "generate expects one request object");
        return nullptr;
    }
    auto *task = new GenerationTask();
    std::string error;
    if (!ParseGenerationRequest(env, argv[0], task, &error)) {
        delete task;
        napi_throw_type_error(env, nullptr, error.c_str());
        return nullptr;
    }
    return QueuePromise(env, task, "DeepSeaGenerate", ExecuteGeneration, CompleteGeneration);
}

napi_value Init(napi_env env, napi_value exports) {
    napi_property_descriptor descriptors[] = {
        {"healthCheck", nullptr, HealthCheck, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"engineBuildInfo", nullptr, EngineBuildInfo, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"copyRawFile", nullptr, CopyRawFile, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"generate", nullptr, Generate, nullptr, nullptr, nullptr, napi_default, nullptr},
    };
    if (napi_define_properties(env, exports, sizeof(descriptors) / sizeof(descriptors[0]), descriptors) != napi_ok) {
        return nullptr;
    }
    return exports;
}

} // namespace

EXTERN_C_START
static napi_module deepseaNativeModule = {
    .nm_version = 1,
    .nm_flags = 0,
    .nm_filename = nullptr,
    .nm_register_func = Init,
    .nm_modname = "entry",
    .nm_priv = nullptr,
    .reserved = {0},
};
EXTERN_C_END

extern "C" __attribute__((constructor)) void RegisterDeepSeaNativeModule() {
    napi_module_register(&deepseaNativeModule);
}
