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
# password_vault_manager has one branch and no release branches, so every
# engine build, a release one too, takes develop. There is no config.sh tier
# for the branch, so this sets the package's environment variable; -b still
# overrides it, as a custom or orchestrator build of another branch does.
#
PVMD_GIT_BRANCH="${PVMD_GIT_BRANCH:-develop}"
#
# The package is made from pvmd's image as the pvmd-image job pushed it (built,
# tested and checked there), so nothing is compiled here. The build pulls and
# saves the image, so it needs the host's docker daemon.
#
PACKAGE_NEEDS_DOCKER="true"
#
# The package ships the image's own CycloneDX SBOM; the deep scan picks it up,
# so the engine SBOM lists what is inside the image.
#
SBOM_DEEP_SCAN="true"

#
# The packaging lives in the repo's pvmd/ folder, so this is
# install_build_deps_from_control_file pointed at pvmd/debian/control.
#
function prepare() {
	logmust pushd "$WORKDIR/repo/pvmd"
	logmust sudo env DEBIAN_FRONTEND=noninteractive mk-build-deps --install \
		--tool='apt-get -o Debug::pkgProblemResolver=yes --no-install-recommends --yes' \
		debian/control
	logmust popd
}

function build() {
	local version

	logmust cd "$WORKDIR/repo/pvmd"

	#
	# The package version is pvmd's version plus this build's revision. The
	# image is the newest one pushed from the branch being built.
	#
	PACKAGE_VERSION="$(sed -n 's/^version=//p' ../gradle.properties)"
	export PVMD_IMAGE="docker-dev.delphix.com/delphix-pvmd:latest-${PACKAGE_GIT_BRANCH//\//-}"
	logmust set_changelog delphix-pvmd
	logmust dpkg-buildpackage -b -us -uc

	version="$(dpkg-parsechangelog -S Version)"
	logmust bash packaging/test/check-deb.sh "../delphix-pvmd_${version}_amd64.deb" "$version"
	logmust mv "../delphix-pvmd_${version}_amd64.deb" "$WORKDIR/artifacts/"
}
