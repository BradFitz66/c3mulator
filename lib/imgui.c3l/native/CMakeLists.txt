cmake_minimum_required(VERSION 3.24)
project(imgui_c3 LANGUAGES CXX)

include(FetchContent)

FetchContent_Declare(imgui
    URL https://github.com/ocornut/imgui/archive/b48d1afbe8ee8b238e2961dc363a949dd7304e23.tar.gz
    URL_HASH SHA256=747c5a465a05c4ef5b4a09e2e0e3d0ce2bc76b31420f0f5af33df470907cf893
)
# Only the headers are needed: the application links its existing SDL3 library.
FetchContent_Declare(sdl_headers
    URL https://github.com/libsdl-org/SDL/archive/f5e5f6588921eed3d7d048ce43d9eb1ff0da0ffc.tar.gz
    URL_HASH SHA256=7f80bce51b7179bab472e75b90ce8ac06b162b3da8e19feadecee5acea07dbfb
    SOURCE_SUBDIR headers_only
)
FetchContent_MakeAvailable(imgui sdl_headers)

add_library(imgui_c3 STATIC
    imgui_c3.cpp
    ${imgui_SOURCE_DIR}/imgui.cpp
    ${imgui_SOURCE_DIR}/imgui_draw.cpp
    ${imgui_SOURCE_DIR}/imgui_tables.cpp
    ${imgui_SOURCE_DIR}/imgui_widgets.cpp
    ${imgui_SOURCE_DIR}/imgui_demo.cpp
    ${imgui_SOURCE_DIR}/backends/imgui_impl_sdl3.cpp
    ${imgui_SOURCE_DIR}/backends/imgui_impl_sdlrenderer3.cpp
)
target_compile_features(imgui_c3 PRIVATE cxx_std_11)
target_include_directories(imgui_c3 PRIVATE
    ${imgui_SOURCE_DIR}
    ${imgui_SOURCE_DIR}/backends
    ${sdl_headers_SOURCE_DIR}/include
)
set_target_properties(imgui_c3 PROPERTIES
    POSITION_INDEPENDENT_CODE ON
    MSVC_RUNTIME_LIBRARY MultiThreadedDLL
)
# Keep ImGui's API contract checks enabled in the installed library.
if(MSVC)
    target_compile_options(imgui_c3 PRIVATE /UNDEBUG)
else()
    target_compile_options(imgui_c3 PRIVATE -UNDEBUG)
endif()

if(CMAKE_SYSTEM_PROCESSOR MATCHES "^(AMD64|amd64|x86_64)$")
    set(c3_arch x64)
elseif(CMAKE_SYSTEM_PROCESSOR MATCHES "^(ARM64|arm64|aarch64)$")
    set(c3_arch aarch64)
else()
    message(FATAL_ERROR "Unsupported C3 architecture: ${CMAKE_SYSTEM_PROCESSOR}")
endif()
if(WIN32)
    if(NOT MSVC)
        message(FATAL_ERROR "Use MSVC to match the bundled Windows SDL3 library")
    endif()
    if(CMAKE_GENERATOR_PLATFORM STREQUAL "ARM64")
        set(c3_arch aarch64)
    elseif(CMAKE_GENERATOR_PLATFORM STREQUAL "x64")
        set(c3_arch x64)
    elseif(CMAKE_GENERATOR_PLATFORM STREQUAL "Win32")
        message(FATAL_ERROR "32-bit Windows is not supported by this package")
    endif()
    set(c3_os windows)
elseif(APPLE)
    set(c3_os macos)
elseif(CMAKE_SYSTEM_NAME STREQUAL "Linux")
    set(c3_os linux)
else()
    message(FATAL_ERROR "Unsupported C3 platform: ${CMAKE_SYSTEM_NAME}")
endif()
set(c3_target "${c3_os}-${c3_arch}")
if(NOT c3_target MATCHES "^(windows-x64|windows-aarch64|linux-x64|macos-aarch64)$")
    message(FATAL_ERROR "No package manifest target for ${c3_target}")
endif()

install(TARGETS imgui_c3 ARCHIVE DESTINATION ${c3_target})
install(FILES ${imgui_SOURCE_DIR}/LICENSE.txt DESTINATION licenses RENAME imgui.txt)
install(FILES ${sdl_headers_SOURCE_DIR}/LICENSE.txt DESTINATION licenses RENAME SDL.txt)
