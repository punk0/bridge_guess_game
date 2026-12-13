# The bridge physics as a GDExtension (see src/bridge_core.h).
#   cmake -S native -B native/build -DCMAKE_BUILD_TYPE=Release
#   cmake --build native/build -j
# The library goes to bin/ at the project root, named for bridge_core.gdextension.
cmake_minimum_required(VERSION 3.17)
project(bridge_core LANGUAGES CXX)

# Built against the Godot 4.8 API (the version this project uses).
set(GODOTCPP_API_VERSION "4.8" CACHE STRING "")
add_subdirectory(godot-cpp)

add_library(bridge_core SHARED src/bridge_core.cpp src/register_types.cpp)
target_link_libraries(bridge_core PRIVATE godot-cpp)

# Results must match the GDScript physics bit for bit, on every device: plain
# IEEE double arithmetic, no fused multiply-add (ARM compilers fuse by
# default), no fast-math.
target_compile_options(bridge_core PRIVATE -ffp-contract=off -fno-fast-math)

get_target_property(GODOTCPP_SUFFIX godot-cpp GODOTCPP_SUFFIX)
set_target_properties(bridge_core PROPERTIES
    CXX_STANDARD 17
    CXX_EXTENSIONS OFF
    CXX_VISIBILITY_PRESET hidden
    POSITION_INDEPENDENT_CODE ON
    PREFIX "lib"
    OUTPUT_NAME "bridge_core${GODOTCPP_SUFFIX}"
    LIBRARY_OUTPUT_DIRECTORY "$<1:${CMAKE_CURRENT_SOURCE_DIR}/../bin>"
)
