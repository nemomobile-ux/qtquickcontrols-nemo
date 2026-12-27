set(TESTNAME qmldialogs)

add_executable(ut_${TESTNAME} main.cpp)

target_compile_definitions(ut_${TESTNAME} PRIVATE
    QUICK_TEST_SOURCE_DIR="${CMAKE_CURRENT_SOURCE_DIR}")

# Exported, so that the Nemo plugin reads the window animation setting of main.cpp
set_target_properties(ut_${TESTNAME} PROPERTIES ENABLE_EXPORTS ON)

target_link_libraries(ut_${TESTNAME}
    Qt6::QuickTest
    PkgConfig::MLITE)

add_test(NAME ut_${TESTNAME} COMMAND ut_${TESTNAME} -import ${CMAKE_BINARY_DIR})
set_tests_properties(ut_${TESTNAME} PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen")

add_test(NAME ut_${TESTNAME}_noanimation COMMAND ut_${TESTNAME} -import ${CMAKE_BINARY_DIR}
    -input ${CMAKE_CURRENT_SOURCE_DIR}/noanimation.qml)
set_tests_properties(ut_${TESTNAME}_noanimation PROPERTIES
    ENVIRONMENT "QT_QPA_PLATFORM=offscreen;NEMO_TEST_WINDOW_ANIMATION=0")
