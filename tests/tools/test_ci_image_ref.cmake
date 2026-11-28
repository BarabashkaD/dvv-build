# Tests for tools/ci-image-ref.cmake on throw-away image files.
# Run: cmake -DWORK_DIR=<scratch dir> -P tests/tools/test_ci_image_ref.cmake
cmake_minimum_required(VERSION 4.2)
if(NOT DEFINED WORK_DIR)
    message(FATAL_ERROR "pass -DWORK_DIR=<scratch directory>")
endif()
set(real_root "${CMAKE_CURRENT_LIST_DIR}/../..")
cmake_path(NORMAL_PATH real_root)
# The tool reads the runner account with id; a host without it (Windows) has nothing to test.
find_program(ID id)
if(NOT ID)
    message(STATUS "test_ci_image_ref: skipped, no id program on this host")
    return()
endif()
execute_process(COMMAND "${ID}" -u OUTPUT_VARIABLE uid OUTPUT_STRIP_TRAILING_WHITESPACE)
execute_process(COMMAND "${ID}" -g OUTPUT_VARIABLE gid OUTPUT_STRIP_TRAILING_WHITESPACE)
set(user "${uid}:${gid}")

file(REMOVE_RECURSE "${WORK_DIR}")
file(MAKE_DIRECTORY "${WORK_DIR}")
set(script "${real_root}/tools/ci-image-ref.cmake")
set(digest "sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef")
set(ref "dvv-build-ci@${digest}")
set(options "--user ${user} --init --ipc=host --security-opt seccomp=unconfined --ulimit core=0:-1")
set(expected "image=ghcr.io/barabashkad/${ref}\nuser=${user}\noptions=${options}\n")

# run(<script> [-D...]): sets out, err, status.
# A function, not a macro: a macro re-parses its arguments, and a Windows path such as X:\a\_temp
# then fails as an invalid escape.
function(run tool)
    execute_process(COMMAND "${CMAKE_COMMAND}" ${ARGN} -P "${tool}"
                    RESULT_VARIABLE status OUTPUT_VARIABLE out ERROR_VARIABLE err)
    set(status "${status}" PARENT_SCOPE)
    set(out "${out}" PARENT_SCOPE)
    set(err "${err}" PARENT_SCOPE)
endfunction()

# expect_ok(<name> <file text> <owner>): the tool prints the expected three lines.
function(expect_ok name text owner)
    file(WRITE "${WORK_DIR}/${name}.txt" "${text}")
    run("${script}" "-DOWNER=${owner}" "-DIMAGE_FILE=${WORK_DIR}/${name}.txt")
    if(NOT status EQUAL 0 OR NOT out STREQUAL expected)
        message(FATAL_ERROR "FAIL ${name}: status ${status}\nout:\n${out}\nerr:\n${err}")
    endif()
endfunction()

# expect_fail(<name> <file text or <none>> <owner> <error fragment>).
function(expect_fail name text owner fragment)
    set(file "${WORK_DIR}/${name}.txt")
    if(NOT text STREQUAL "<none>")
        file(WRITE "${file}" "${text}")
    endif()
    run("${script}" "-DOWNER=${owner}" "-DIMAGE_FILE=${file}")
    # CMake wraps long messages: compare with the white space folded.
    string(REGEX REPLACE "[ \t\r\n]+" " " flat "${err}")
    string(FIND "${flat}" "${fragment}" at)
    if(status EQUAL 0 OR at EQUAL -1 OR NOT out STREQUAL "")
        message(FATAL_ERROR "FAIL ${name}: expected an error with '${fragment}', status ${status}\n"
                            "out:\n${out}\nerr:\n${err}")
    endif()
endfunction()

# Good files: the owner is lowercased, a repository after the slash is dropped, CRLF and a missing
# final line end are accepted.
expect_ok(good "${ref}\n" BarabashkaD)
expect_ok(good-repo "${ref}\n" BarabashkaD/dvv-build)
expect_ok(good-lower "${ref}\n" barabashkad)
expect_ok(good-crlf "${ref}\r\n" BarabashkaD)
expect_ok(good-no-eol "${ref}" BarabashkaD)

# Malformed image files.
set(must "must hold exactly one line")
expect_fail(empty "" BarabashkaD "${must}")
expect_fail(blank-line "\n" BarabashkaD "${must}")
expect_fail(two-lines "${ref}\n${ref}\n" BarabashkaD "${must}")
expect_fail(trailing-blank "${ref}\n\n" BarabashkaD "${must}")
expect_fail(leading-space " ${ref}\n" BarabashkaD "${must}")
expect_fail(trailing-space "${ref} \n" BarabashkaD "${must}")
expect_fail(env-line "DVV_CI_IMAGE: ${ref}\n" BarabashkaD "${must}")
expect_fail(short "dvv-build-ci@sha256:0123456789abcdef\n" BarabashkaD "${must}")
string(TOUPPER "${digest}" upper)
expect_fail(upper "dvv-build-ci@${upper}\n" BarabashkaD "${must}")
expect_fail(tag "dvv-build-ci:inputs-0123456789abcdef\n" BarabashkaD "${must}")
expect_fail(other-name "other@${digest}\n" BarabashkaD "${must}")
expect_fail(full-ref "ghcr.io/barabashkad/${ref}\n" BarabashkaD "${must}")
expect_fail(missing "<none>" BarabashkaD "not found")
# The error names the first line it found.
expect_fail(named "dvv-build-ci@sha256:abc\n" BarabashkaD "found 'dvv-build-ci@sha256:abc'")

# Bad owners.
expect_fail(owner-empty "${ref}\n" "" "pass -DOWNER")
expect_fail(owner-space "${ref}\n" "a b" "does not name a GitHub account")
expect_fail(owner-hyphen "${ref}\n" "-abc" "does not name a GitHub account")
expect_fail(owner-double "${ref}\n" "a--b" "does not name a GitHub account")
expect_fail(owner-slash "${ref}\n" "/dvv-build" "does not name a GitHub account")

# A path with backslashes (a Windows runner's temp folder) fails cleanly as a missing file.
run("${script}" -DOWNER=BarabashkaD "-DIMAGE_FILE=X:\\a\\_temp\\x\\missing.txt")
string(REGEX REPLACE "[ \t\r\n]+" " " flat "${err}")
if(status EQUAL 0 OR NOT flat MATCHES "not found" OR flat MATCHES "Syntax error")
    message(FATAL_ERROR "FAIL backslash path: status ${status}\nerr:\n${err}")
endif()

# Without IMAGE_FILE the tool reads ci-image/image.txt next to its own folder.
set(fx "${WORK_DIR}/fx")
file(MAKE_DIRECTORY "${fx}/tools" "${fx}/ci-image")
file(COPY_FILE "${script}" "${fx}/tools/ci-image-ref.cmake")
file(WRITE "${fx}/ci-image/image.txt" "${ref}\n")
run("${fx}/tools/ci-image-ref.cmake" -DOWNER=BarabashkaD)
if(NOT status EQUAL 0 OR NOT out STREQUAL expected)
    message(FATAL_ERROR "FAIL default file: status ${status}\nout:\n${out}\nerr:\n${err}")
endif()

# The repository's own image file is valid.
run("${script}" -DOWNER=BarabashkaD)
if(NOT status EQUAL 0
   OR NOT out MATCHES "^image=ghcr.io/barabashkad/dvv-build-ci@sha256:[0-9a-f]+\n")
    message(FATAL_ERROR "FAIL ci-image/image.txt: status ${status}\nout:\n${out}\nerr:\n${err}")
endif()

message(STATUS "test_ci_image_ref: all tests passed")
