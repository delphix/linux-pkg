#!/usr/bin/env bash
#
# Copyright 2021, 2023 Delphix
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

DEFAULT_PACKAGE_GIT_URL=none
SBOM_DEEP_SCAN="false"
SKIP_COPYRIGHTS_CHECK=true

#
# IMPORTANT NOTE
# --------------
#
# Debian packages (debs) that are not built from source by linux-pkg can be
# added to this "meta-package". As a general rule, pre-built debs should only
# be added here when they have been fetched from a trusted third-party
# package archive.
#
# Here are some valid reasons for adding new debs here:
# - There are bugs with a recent version of a package provided by Ubuntu and
#   we want to pin an older version of that package.
# - Ubuntu provides a version of a package that is too old, and the package's
#   maintainers provide a more recent version of the package. Note that in this
#   case, you may also look into adding the maintainer's archive to the
#   linux-package-mirror PPAs list.
#
# To add a new deb here, upload that deb to the linux-pkg/misc-debs directory
# in artifcatory and note the deb's SHA256. Be explicit on where this deb
# was fetched from and why it was added to this list.
#
# When removing debs from this list, you should not remove them from artifactory
# as they would used when rebuilding older releases.
#

function fetch() {
	logmust cd "$WORKDIR/artifacts"

	local debs=(
		# mount-s3 (Mountpoint for Amazon S3) v1.22.3 — FUSE driver for mounting S3 buckets.
		# mount-s3 has no apt repository; fetched from AWS S3 and uploaded to Artifactory.
		# Source: https://s3.amazonaws.com/mountpoint-s3-release/latest/x86_64/mount-s3.deb
		# Required by HM-5952 (Hyperscale Snowflake connector S3 staging mounts). DLPXECO-13872.
		"mount-s3_1.22.3_amd64.deb 259a793b1233258b35ce5ce902df177393542fd76dd2a606f07e800e28591df6"

		# perl / perl-base / perl-modules-5.38 / libperl5.38t64 5.38.2-3.2ubuntu0.9 —
		# Ubuntu Security Notification for Perl Vulnerabilities (USN-9806-1), including
		# CVE-2026-148636 (resource exhaustion in CPAN::Meta::YAML). Backported to the
		# release-track appliance, which was still on 5.38.2-3.2ubuntu0.7.
		# DLPX-102112, DLPX-102114.
		"perl_5.38.2-3.2ubuntu0.9_amd64.deb fac87010cabe4c2967fccc6498d49296407fde7a18ac5399696ee34f9f3d6fa4"
		"perl-base_5.38.2-3.2ubuntu0.9_amd64.deb ce5c683479917ff4b70b0b2f772820a80cbe4ac6860a84091d05a4cf5921eba7"
		"perl-modules-5.38_5.38.2-3.2ubuntu0.9_all.deb 7792f163446341a1769213b28bcc5208957fe9cba6989f7e701efe995f419a1e"
		"libperl5.38t64_5.38.2-3.2ubuntu0.9_amd64.deb 623cf9f96b1d1fe97462933f8cf5b09cf3a96f2f96615408fb96f047c4c497c3"
		# USN-9846-1 (DLPX-102143): backport vim (vim, vim-common, vim-runtime)
		# to 2:9.1.0016-1ubuntu7.22 on the release-track appliance. Fixes
		# CVE-2026-151185. Fetched from the Ubuntu noble-security/noble-updates
		# pocket, which is the archive the Delphix mirror was relaying when the
		# develop snapshot absorbed the fix.
		"vim_2:9.1.0016-1ubuntu7.22_amd64.deb cbe554d6293170d56c86a6d7a15ea9beb433447f6a23188faef38a58428461f9"
		"vim-common_2:9.1.0016-1ubuntu7.22_all.deb cc74833b09cc4e479b6f995069c5a6cca4d169afacdc84ad1203b1c833c6164a"
		"vim-runtime_2:9.1.0016-1ubuntu7.22_all.deb a3aeaa7e1745164a6d536bb5e70c86ef6a96dc7a8d1ce6ff79a76700e15cb825"
		# USN-9881-1 (DLPX-102151): backport talloc 2.4.2-1ubuntu0.1 to the
		# release-track appliance. Fixes CVE-2026-151236. Fetched from the
		# Ubuntu noble-security/noble-updates pocket, which is the archive the
		# Delphix mirror was relaying when the develop snapshot absorbed the fix.
		"libtalloc2_2.4.2-1ubuntu0.1_amd64.deb 44364f1bdecfda3ed25fcb2ccf9187f90e30459df19801d4c0b2231df5a0cf83"
		# USN-9867-1 (DLPX-102149): backport shadow (login, passwd) to
		# 1:4.13+dfsg1-4ubuntu3.4 on the release-track appliance. Fixes
		# CVE-2026-150246. Fetched from the Ubuntu noble-security/noble-updates
		# pocket, which is the archive the Delphix mirror was relaying when the
		# develop snapshot absorbed the fix.
		"login_1:4.13+dfsg1-4ubuntu3.4_amd64.deb 6b746d6b5a1181d3b966edcaa7c7fa7cdeda5049153ba6f41cfeedae973616b0"
		"passwd_1:4.13+dfsg1-4ubuntu3.4_amd64.deb 58a25490f051a4e0d40407d908d619c60c0dfecf23fa6bc1fb8af3c93227a892"

		# libpython3.12t64 / libpython3.12-stdlib / python3.12-minimal / python3.12 /
		# libpython3.12-minimal 3.12.3-1ubuntu0.19 — Ubuntu Security Notification for
		# Python Vulnerabilities (USN-9851-1), bundling CVE-2026-0864, CVE-2026-103995,
		# CVE-2026-114583, CVE-2026-115559, CVE-2026-115791, CVE-2026-116566,
		# CVE-2026-12345, CVE-2026-124249, CVE-2026-147483, CVE-2026-15310,
		# CVE-2026-15806, CVE-2026-16052, CVE-2026-17084, CVE-2026-18503,
		# CVE-2026-19552, CVE-2026-19672, CVE-2026-6879, CVE-2026-87910. Backported to
		# the release-track appliance, which was still on 3.12.3-1ubuntu0.18.
		# DLPX-102122.
		"libpython3.12-minimal_3.12.3-1ubuntu0.19_amd64.deb f2dbc60ff8cbc3a6b956c0b2f5c43cc5138294e3859ad435dd926bb2064b0a2f"
		"libpython3.12-stdlib_3.12.3-1ubuntu0.19_amd64.deb 0c5aba8692e8c0367f0a9fa3ac47715771f078e6c82e4da1e8813fa4968958f4"
		"libpython3.12t64_3.12.3-1ubuntu0.19_amd64.deb 263cf5743856004df02a9e1ee8ccd3f71678cb686e819017c3d0058b60bbebd8"
		"python3.12_3.12.3-1ubuntu0.19_amd64.deb c24a9c2ad1185acaaec0850920d8c99c15180bda1d61c7f70144c3533060e5a4"
		"python3.12-minimal_3.12.3-1ubuntu0.19_amd64.deb 88a2a37ce8d1d0bbf3a55728ece8c93b79542b9cbcac267a5431d766075498cd"
	)

	local url="http://artifactory.delphix.com/artifactory/linux-pkg/misc-debs"

	echo "Fetched debs:" >BUILD_INFO
	local entry
	for entry in "${debs[@]}"; do
		local deb sha256
		deb=$(echo "$entry" | awk '{print $1}')
		sha256=$(echo "$entry" | awk '{print $2}')
		[[ -n "$deb" && -n "$sha256" ]] || die "Invalid entry '$entry'"

		logmust fetch_file_from_artifactory "$url/$deb" "$sha256"

		echo "$entry" >>BUILD_INFO
	done
}

function build() {
	return
	# Nothing to do, all the logic is done in fetch().
}
