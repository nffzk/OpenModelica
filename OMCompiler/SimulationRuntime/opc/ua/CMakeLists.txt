cmake_minimum_required(VERSION 3.14)
project(omopcua C)

set(OMC_SIMRT_ROOT ${CMAKE_CURRENT_SOURCE_DIR}/../..)
set(OMC_GC_INCLUDE_DIR ${CMAKE_SOURCE_DIR}/OMCompiler/3rdParty/gc/include)

add_library(omopcua_shared SHARED
  omc_opc_ua.c
)

add_library(omopcua_static STATIC
  omc_opc_ua.c
)

target_include_directories(omopcua_shared
  PRIVATE
    ${OMC_SIMRT_ROOT}
    ${OMC_SIMRT_ROOT}/c
    ${CMAKE_BINARY_DIR}/include/omc
    ${CMAKE_BINARY_DIR}/include/omc/c
    ${OMC_GC_INCLUDE_DIR}
)

target_include_directories(omopcua_static
  PRIVATE
    ${OMC_SIMRT_ROOT}
    ${OMC_SIMRT_ROOT}/c
    ${CMAKE_BINARY_DIR}/include/omc
    ${CMAKE_BINARY_DIR}/include/omc/c
    ${OMC_GC_INCLUDE_DIR}
)

target_compile_definitions(omopcua_shared PRIVATE OM_HAVE_PTHREADS)
target_compile_definitions(omopcua_static PRIVATE OM_HAVE_PTHREADS)

target_link_libraries(omopcua_shared
  PRIVATE
    omc::3rd::opcua
    pthread
)

if(WIN32)
  target_link_libraries(omopcua_shared PRIVATE ws2_32)
endif()

target_link_libraries(omopcua_static
  PRIVATE
    omc::3rd::opcua
    pthread
)

set_target_properties(omopcua_shared PROPERTIES
  OUTPUT_NAME omopcua
  POSITION_INDEPENDENT_CODE ON
)

set_target_properties(omopcua_static PROPERTIES
  OUTPUT_NAME omopcua
  POSITION_INDEPENDENT_CODE ON
)

install(TARGETS omopcua_shared omopcua_static
  LIBRARY DESTINATION lib/aarch64-linux-gnu/omc
  ARCHIVE DESTINATION lib/aarch64-linux-gnu/omc
  RUNTIME DESTINATION bin
)