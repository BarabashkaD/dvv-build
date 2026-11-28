# Prints how the dvv Linux jobs run in the CI image: the image reference, the account the
# container runs as and the container options. dvv-ci.yml writes the output to $GITHUB_OUTPUT; an
# application's release workflow can run it on its pinned dvv-build to build in the image that
# CI tests in.
#   cmake -DOWNER=<account>[/<repository>] [-DIMAGE_FILE=<file>] -P tools/ci-image-ref.cmake
# OWNER is the account that hosts the image on GHCR: a repository name after a slash is dropped and
# the account is lowercased (GHCR names are lowercase). IMAGE_FILE defaults to ci-image/image.txt
# next to this script's folder; it holds exactly one line dvv-build-ci@sha256:<64 hex digits>, the
# image that ci-image.yml published for the inputs of this dvv-build (a CR before the line end and
# a final line end are allowed, nothing else).
# Output, three lines on standard output:
#   image=ghcr.io/<owner>/dvv-build-ci@sha256:<digest>
#   user=<uid>:<gid>            the account running this script (`id -u`, `id -g`): the runner
#                               account of the host, since tests must not run as root
#   options=<container options> for the job's container.options:
#     --user <uid>:<gid>  the account above
#     --init              tini reaps orphans as the host's init does
#     --ipc=host          the host's IPC namespace and /dev/shm
#     --security-opt seccomp=unconfined
#                         no seccomp filter, as on the host (TSan's personality(ADDR_NO_RANDOMIZE)
#                         re-exec)
#     --ulimit core=0:-1  the host's soft core limit is 0: crash and death tests must not write
#                         core files
# It runs on the bare runner host, before any tool is installed: the CMake of the runner image.
cmake_minimum_required(VERSION 3.20)

if(NOT DEFINED OWNER OR OWNER STREQUAL "")
    message(FATAL_ERROR "ci-image-ref: pass -DOWNER=<account> (the account that hosts the image)")
endif()
string(REGEX REPLACE "/.*$" "" owner "${OWNER}")
string(TOLOWER "${owner}" owner)
# GitHub account names: letters, digits and single hyphens, not at either end.
if(NOT owner MATCHES "^[a-z0-9]([a-z0-9-]*[a-z0-9])?$" OR owner MATCHES "--")
    message(FATAL_ERROR "ci-image-ref: '${OWNER}' does not name a GitHub account")
endif()

if(NOT DEFINED IMAGE_FILE OR IMAGE_FILE STREQUAL "")
    set(IMAGE_FILE "${CMAKE_CURRENT_LIST_DIR}/../ci-image/image.txt")
endif()
cmake_path(NORMAL_PATH IMAGE_FILE)
if(NOT EXISTS "${IMAGE_FILE}" OR IS_DIRECTORY "${IMAGE_FILE}")
    message(FATAL_ERROR "ci-image-ref: ${IMAGE_FILE} not found")
endif()
file(READ "${IMAGE_FILE}" text)
# CMake regular expressions have no {n}.
string(REPEAT "[0-9a-f]" 64 hex64)
if(NOT text MATCHES "^(dvv-build-ci@sha256:${hex64})\r?\n?$")
    string(REGEX REPLACE "\n.*$" "" first "${text}")
    message(FATAL_ERROR "ci-image-ref: ${IMAGE_FILE} must hold exactly one line "
                        "'dvv-build-ci@sha256:<64 hex digits>', found '${first}'")
endif()
set(ref "${CMAKE_MATCH_1}")

find_program(ID id)
if(NOT ID)
    message(FATAL_ERROR "ci-image-ref: no 'id' program to read the runner account")
endif()
foreach(flag u g)
    execute_process(COMMAND "${ID}" -${flag} RESULT_VARIABLE status OUTPUT_VARIABLE value
                    ERROR_VARIABLE err OUTPUT_STRIP_TRAILING_WHITESPACE)
    if(NOT status EQUAL 0 OR NOT value MATCHES "^[0-9]+$")
        message(FATAL_ERROR "ci-image-ref: id -${flag} failed: '${value}' ${err}")
    endif()
    set(id_${flag} "${value}")
endforeach()
set(user "${id_u}:${id_g}")

set(options "--user ${user} --init --ipc=host --security-opt seccomp=unconfined --ulimit core=0:-1")
execute_process(COMMAND "${CMAKE_COMMAND}" -E echo "image=ghcr.io/${owner}/${ref}")
execute_process(COMMAND "${CMAKE_COMMAND}" -E echo "user=${user}")
execute_process(COMMAND "${CMAKE_COMMAND}" -E echo "options=${options}")
