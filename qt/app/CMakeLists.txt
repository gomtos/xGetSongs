# xgscrash: the crash handlers and the minidump writer (no widgets), so that the crash probe of the tests links them without the
# rest of the app. dbghelp is linked at load time: nothing is loaded when a crash happens.
add_library(xgscrash STATIC crash_dump.h crash_dump.cpp)
target_include_directories(xgscrash PUBLIC ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(xgscrash PUBLIC xgscore dbghelp)
xgs_target_defaults(xgscrash)

# xgsapp: the widgets of the app (the window, the playlists dialogs, the about dialog, the single instance) and the assembly of
# the real engine (AppServices). A library so that the widget tests (qt/tests/app) link the same code as the exe.
add_library(xgsapp STATIC
    app_services.h app_services.cpp
    main_window.h main_window.cpp
    playlists_dialog.h playlists_dialog.cpp
    playlist_entry_dialog.h playlist_entry_dialog.cpp
    about_dialog.h about_dialog.cpp
    single_instance.h single_instance.cpp
    diagnostics.h diagnostics.cpp)
target_include_directories(xgsapp PUBLIC ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(xgsapp PUBLIC xgsui xgswebview xgscrash Qt6::Widgets user32)
target_compile_definitions(xgsapp PRIVATE XGS_APP_VERSION="${PROJECT_VERSION}")
xgs_target_defaults(xgsapp)

# xGetSongs.exe: a GUI program (no console). The static Qt links its default plugins (qwindows, the modern Windows style, the
# Schannel TLS backend) by itself. app.qrc carries the style sheet.
set(CMAKE_AUTORCC ON)
# The icon and the version information (app.rc.in): the version is the project's, the copyright line the one of LICENSE.
enable_language(RC)
file(STRINGS "${PROJECT_SOURCE_DIR}/../LICENSE" XGS_LEGAL_COPYRIGHT REGEX "^Copyright" LIMIT_COUNT 1)
if(NOT XGS_LEGAL_COPYRIGHT)
    message(FATAL_ERROR "no Copyright line in LICENSE")
endif()
set(XGS_VERSION_COMMAS "${PROJECT_VERSION_MAJOR},${PROJECT_VERSION_MINOR},${PROJECT_VERSION_PATCH},0")
configure_file(app.rc.in "${CMAKE_CURRENT_BINARY_DIR}/app.rc" @ONLY)
set_source_files_properties("${CMAKE_CURRENT_BINARY_DIR}/app.rc" PROPERTIES OBJECT_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/icon.ico")
add_executable(xGetSongs WIN32 main.cpp app.qrc app.qss "${CMAKE_CURRENT_BINARY_DIR}/app.rc")
target_link_libraries(xGetSongs PRIVATE xgsapp)
target_compile_definitions(xGetSongs PRIVATE XGS_APP_VERSION="${PROJECT_VERSION}")
xgs_target_defaults(xGetSongs)
# dbghelp.dll (the crash dump) is linked at load time; this makes Windows look for it, and for every other DLL the exe
# loads, in System32 only (LOAD_LIBRARY_SEARCH_SYSTEM32), never in the exe's folder. The exe only: the tests need not.
target_link_options(xGetSongs PRIVATE /DEPENDENTLOADFLAG:0x800)
