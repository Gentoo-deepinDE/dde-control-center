cmake_minimum_required(VERSION 3.18)

if (BUILD_PLUGIN)
    set(launcher_Name launcher)

    file(GLOB_RECURSE launcher_SRCS
        "operation/*.cpp"
        "operation/*.h"
    )

    add_library(${launcher_Name} MODULE
        ${launcher_SRCS}
    )

    target_link_libraries(${launcher_Name} PRIVATE
        ${DCC_FRAME_Library}
        ${DTK_NS}::Core
        ${DTK_NS}::Gui
        ${QT_NS}::Core
        ${QT_NS}::Qml
    )

    dcc_install_plugin(NAME ${launcher_Name} TARGET ${launcher_Name})
endif()
