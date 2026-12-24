set(TESTNAME installedmodule)

set(SRC
    ut_${TESTNAME}.cpp
    ut_${TESTNAME}.h
)

add_executable(ut_${TESTNAME} ${SRC})

# The test installs the project into this folder and loads the modules from there
target_compile_definitions(ut_${TESTNAME} PRIVATE
    CMAKE_COMMAND="${CMAKE_COMMAND}"
    INSTALL_ROOT="${CMAKE_CURRENT_BINARY_DIR}/root"
    INSTALLED_QML_DIR="${CMAKE_CURRENT_BINARY_DIR}/root${QT_INSTALL_QML}")

target_link_libraries(ut_${TESTNAME}
    Qt6::Core
    Qt6::Test
    Qt6::Qml
    Qt6::Quick)

add_test(NAME ut_${TESTNAME} COMMAND ut_${TESTNAME})
set_tests_properties(ut_${TESTNAME} PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen")
