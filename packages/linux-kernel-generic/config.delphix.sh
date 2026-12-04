#!/usr/bin/env bash
#
# Copyright 2020 Delphix
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#

# shellcheck disable=SC2034
DEFAULT_PACKAGE_GIT_URL="https://github.com/delphix/linux-kernel-generic.git"

UPSTREAM_GIT_URL="https://git.launchpad.net/~ubuntu-kernel/ubuntu/+source/linux/+git/${UBUNTU_DISTRIBUTION}"
# Note: UPSTREAM_GIT_BRANCH is not used here
UPSTREAM_GIT_BRANCH="none"

#
# Ensure that Delphix's version of the rust toolchain is
# installed rather than Ubuntu's version.
#
PACKAGE_DEPENDENCIES="delphix-rust"

#
# Force push required when syncing with upstream because we perform a rebase.
#
FORCE_PUSH_ON_UPDATE=true

function prepare() {
	logmust kernel_prepare
}

function build() {
	#
	# do_tools_bpftool=false
	#   Ubuntu's resolute kernel source runs the bpftool documentation
	#   step in install-tools whenever do_tools_bpftool is true, even
	#   when do_tools_common is false. That step reads a tools tree that
	#   is only created when do_tools_common is true, so the build fails.
	#   We do not ship the bpftool package built from the kernel source,
	#   or the linux-bpf-dev package (vmlinux.h) that goes with it.
	#
	#   Only generic needs this. Ubuntu's debian/rules sets
	#   do_tools_bpftool=false whenever DEB_SOURCE is not "linux", so the
	#   cloud flavors never reach that block.
	#
	# do_tools_perf_python=false
	#   Ubuntu's install-perarch step installs the perf Python binding
	#   unconditionally, but perf only builds it when its libpython
	#   feature test passes. On the Jenkins builders that test failed
	#   ("No 'Python.h' was found") even with python3-dev installed, so
	#   the install step failed with perf.*.so missing. We do not use
	#   the binding, so do not require it. perf itself is still built
	#   and installed.
	#
	logmust kernel_build "generic" \
		"do_tools_bpftool=false" \
		"do_tools_perf_python=false"
}

function update_upstream() {
	logmust kernel_update_upstream "generic"
}

function merge_with_upstream() {
	logmust kernel_merge_with_upstream
}
