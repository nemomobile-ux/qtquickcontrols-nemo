set(TESTNAME examplepages)

add_executable(ut_${TESTNAME} main.cpp)

target_compile_definitions(ut_${TESTNAME} PRIVATE
    QUICK_TEST_SOURCE_DIR="${CMAKE_CURRENT_SOURCE_DIR}")

target_link_libraries(ut_${TESTNAME}
    Qt6::QuickTest)

add_test(NAME ut_${TESTNAME} COMMAND ut_${TESTNAME} -import ${CMAKE_BINARY_DIR})
set_tests_properties(ut_${TESTNAME} PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QML_XHR_ALLOW_FILE_READ=1")
