#!/usr/bin/env bash
#
# Copyright 2026 Delphix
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

source "$PWD/lib/common.sh"

DEFAULT_PACKAGE_GIT_URL="https://github.com/delphix/password_vault_manager.git"
#
# :pvmd:buildDeb builds pvmd's Docker image, starts it to check that it works,
# and saves it into the package, so the build needs the host's docker daemon.
#
PACKAGE_NEEDS_DOCKER="true"
MEND_SCAN_APPLICABLE="true"
#
# The package ships the image's own CycloneDX SBOM; the deep scan picks it up,
# so the engine SBOM lists what is inside the image.
#
SBOM_DEEP_SCAN="true"

function prepare() {
	logmust read_list "$WORKDIR/repo/packaging/build-dependencies"
	logmust install_pkgs "${_RET_LIST[@]}"
}

function build() {
	export JAVA_HOME
	JAVA_HOME="/usr/lib/jvm/java-17-openjdk-amd64/"

	logmust cd "$WORKDIR/repo"

	#
	# Only pvmd's tests run here. The library's tests need vault secrets
	# that a linux-pkg build does not have.
	#
	logmust ./gradlew --no-daemon --stacktrace \
		"-PdebRevision=$PACKAGE_REVISION" \
		:pvmd:test :pvmd:testJava21 :pvmd:testPackagingScripts \
		:pvmd:shellcheckPackaging :pvmd:buildDeb :pvmd:checkDeb

	logmust cp -v pvmd/build/distributions/delphix-pvmd_*.deb "$WORKDIR/artifacts/"
}
