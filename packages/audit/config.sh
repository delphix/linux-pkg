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

#
# Rebuilds Ubuntu's audit source package with one upstream fix applied.
#
# auditd 4.1.2 (Ubuntu 26.04) crashes with SIGSEGV every time it is stopped
# when log_format is RAW, which is what the appliance uses. The auparse state
# is only created for ENRICHED logs, but shutdown always destroys it, and
# auparse_destroy() has no NULL check in 4.1.2. The upstream fix is in audit 4.2
# and later. This package carries it until Ubuntu ships it in resolute-updates;
# removing it then is tracked by TOOL-32850.
#
# There is no git repository for this package. The source comes from the
# Ubuntu archive, and the patch lives in this directory.
#
DEFAULT_PACKAGE_GIT_URL=none
SBOM_DEEP_SCAN="false"

PATCH_NAME=auparse-destroy-guard-null.patch

function fetch() {
	logmust mkdir "$WORKDIR/source"
	logmust cd "$WORKDIR/source"
	logmust apt-get source audit

	#
	# The unpacked directory is named after the upstream version, for
	# example audit-4.1.2. The glob must match exactly one.
	#
	local srcdirs=("$WORKDIR"/source/*/)
	[[ ${#srcdirs[@]} -eq 1 ]] ||
		die "expected one unpacked source directory, got ${#srcdirs[@]}"
	logmust mv "${srcdirs[0]}" "$WORKDIR/repo"

	logmust cd "$WORKDIR/repo"
	echo "Ubuntu source: $(dpkg-parsechangelog -S Source)" \
		"$(dpkg-parsechangelog -S Version)" >>"$WORKDIR/artifacts/BUILD_INFO" ||
		die "failed to record the Ubuntu source version in BUILD_INFO"

	#
	# Only a "3.0 (quilt)" source applies debian/patches/series at build
	# time, so for any other format the patch would be silently left out.
	#
	[[ "$(cat debian/source/format)" == "3.0 (quilt)" ]] ||
		die "expected source format '3.0 (quilt)' in debian/source/format"

	#
	# dpkg-source applies quilt patches with no fuzz, so the dry runs
	# use -F0 to fail here rather than in dpkg-buildpackage.
	#
	if patch -p1 -F0 --dry-run --reverse <"$PKGDIR/patches/$PATCH_NAME" \
		>/dev/null 2>&1; then
		die "The Ubuntu audit source already contains $PATCH_NAME." \
			"Remove packages/audit and its entry in" \
			"package-lists/build/main.pkgs (TOOL-32850)."
	fi
	logmust patch -p1 -F0 --dry-run <"$PKGDIR/patches/$PATCH_NAME"

	logmust cp "$PKGDIR/patches/$PATCH_NAME" debian/patches/
	echo "$PATCH_NAME" >>debian/patches/series ||
		die "failed to add $PATCH_NAME to debian/patches/series"
}

function prepare() {
	logmust install_build_deps_from_control_file
}

function build() {
	logmust dpkg_buildpackage_default
}
