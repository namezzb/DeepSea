cmake_minimum_required(VERSION 3.22.1)
project(DeepSeaContextualQaNative)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)

# The inference engine is pinned as a Git submodule instead of depending on a
# developer-local build artifact. Keep its build CPU-only for the F-050
# feasibility gate; it must run in the signed HAP before any hardware backend
# is considered.
set(DEEPSEA_LLAMA_ROOT "${CMAKE_CURRENT_LIST_DIR}/../../../../../third_party/llama.cpp")
if (NOT EXISTS "${DEEPSEA_LLAMA_ROOT}/CMakeLists.txt")
  message(FATAL_ERROR "Missing third_party/llama.cpp. Run git submodule update --init --recursive.")
endif ()

set(BUILD_SHARED_LIBS OFF CACHE BOOL "" FORCE)
set(LLAMA_BUILD_TESTS OFF CACHE BOOL "" FORCE)
set(LLAMA_BUILD_EXAMPLES OFF CACHE BOOL "" FORCE)
set(LLAMA_BUILD_SERVER OFF CACHE BOOL "" FORCE)
set(LLAMA_BUILD_COMMON OFF CACHE BOOL "" FORCE)
set(LLAMA_CURL OFF CACHE BOOL "" FORCE)
set(GGML_OPENMP OFF CACHE BOOL "" FORCE)
set(GGML_LLAMAFILE OFF CACHE BOOL "" FORCE)
add_subdirectory("${DEEPSEA_LLAMA_ROOT}" "${CMAKE_CURRENT_BINARY_DIR}/llama.cpp")

# DevEco's debug HAP invokes CMake with -O0. That is appropriate for product
# shell debugging, but it makes the CPU quantization kernels unable to finish a
# single 0.5B-model prompt on the real device. Keep the app build mode intact
# and optimize only the sealed local-inference implementation needed by F-050.
foreach (deepsea_inference_target ggml-base ggml-cpu ggml llama)
  if (TARGET ${deepsea_inference_target})
    target_compile_options(${deepsea_inference_target} PRIVATE -O3)
  endif ()
endforeach ()

# `entry` is intentionally the only N-API module name. ArkTS imports it as
# `libentry.so`; future llama.cpp libraries are implementation dependencies,
# not a cross-feature public API.
add_library(entry SHARED
  deepsea_llm_napi.cpp
)

target_compile_options(entry PRIVATE -O3)

target_link_libraries(entry PRIVATE llama PUBLIC libace_napi.z.so)
