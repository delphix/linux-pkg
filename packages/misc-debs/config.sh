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

		# USN-8974-1 (DLPX-100305): backport pcre2 10.42-4ubuntu2.2 to the
		# release-track appliance. Fixes CVE-2026-89161, -86145, -103111. Fetched
		# from the Delphix develop apt mirror (noble-updates/noble-security), which already
		# carries this fix.
		"libpcre2-8-0_10.42-4ubuntu2.2_amd64.deb f41da7cb7e979d6b037ea92650c72ec8ec532ec3c93aa8d5b997207de56695ea"

		# USN-8974-1 (DLPX-100305), follow-up: libpcre2-dev and its sibling libraries
		# must move to 10.42-4ubuntu2.2 together with libpcre2-8-0. libpcre2-dev is
		# pulled in by libselinux-dev and requires libpcre2-8-0, -16-0, -32-0 and
		# -posix3 at its own version, so with only libpcre2-8-0 bumped the build
		# dependency install fails with "held broken packages". Fetched from the
		# Delphix develop apt mirror (noble-updates/noble-security).
		"libpcre2-dev_10.42-4ubuntu2.2_amd64.deb 572714fe3fbe1b49ffb4c5a483223c663a51948e0d8590add1620917326f3d21"
		"libpcre2-16-0_10.42-4ubuntu2.2_amd64.deb a6365e17d88d5fb6223fe2b8cb4c8c65425aeac056e1a212a0151c95e83edf38"
		"libpcre2-32-0_10.42-4ubuntu2.2_amd64.deb 8415cabfaad4fce8633538d93f81f22ee1cef7b74dd7b323741424d17b10d898"
		"libpcre2-posix3_10.42-4ubuntu2.2_amd64.deb 90e4f67c2ce096716520ce190d7ae642714ddf692947bbe66e26272ace3cdf8d"

		# USN-8969-1 (DLPX-100314): backport bind9 1:9.18.39-0ubuntu0.24.04.9 to the
		# release-track appliance. Fixes CVE-2026-94300, -96888, -19630, -97313. Fetched
		# from the Delphix develop apt mirror (noble-updates/noble-security), which already
		# carries this fix.
		"bind9-host_1%3a9.18.39-0ubuntu0.24.04.9_amd64.deb 6230d7e1f6d7a5b356fc1dde8afb3e65574a760ffec4c51018dcfad79a1bc98e"
		"bind9-dnsutils_1%3a9.18.39-0ubuntu0.24.04.9_amd64.deb edb46901460a673ebb73c8d6742a2c0243fee673dff70a53f6ade420ba260f09"
		"bind9-libs_1%3a9.18.39-0ubuntu0.24.04.9_amd64.deb 8398995816db0090f7320717b6fade84f4c7ea353a04282fd4b29d1183b5b2b9"

		# DLPX-101047: backport openjdk-17 17.0.21.1+2-1~24.04.1 to the
		# patch-track appliance. Fixes CVE-2026-114938 ("Java4Shell"). Fetched
		# from the Ubuntu noble-security archive (published 2026-11-18; not yet
		# in the Delphix develop apt mirror snapshot).
		"openjdk-17-jdk-headless_17.0.21.1+2-1~24.04.1_amd64.deb 288c75d61943a1d7284868fae125118aa4b25c31294f090e209f4b0c614f2719"
		"openjdk-17-jre-headless_17.0.21.1+2-1~24.04.1_amd64.deb e7c01b78a2cbbafbb2f7ca9e03b85b4553db2c090ccb3175d8aff00ea47a2d63"

		# USN pending (DLPX-101075, "nginx2root"): backport nginx 1.24.0-2ubuntu7.20 to
		# the patch-track appliance. Fixes CVE-2026-123007, -123634, -123633, -113425.
		# Fetched from the Ubuntu noble-security archive (not yet in the Delphix
		# develop apt mirror snapshot).
		"nginx_1.24.0-2ubuntu7.20_amd64.deb 5076b4e1737d6fe9eddbd0dae4b8bd478f96fb88dad2bfd537de27bdc696e406"
		"nginx-common_1.24.0-2ubuntu7.20_all.deb 5362868fb4499e0547e9daa8a623eb5f59ea8477742f389157e952c689dde301"

		# USN-8996-1 (DLPX-101071): backport apt 2.8.4ubuntu0.1 to the
		# patch-track appliance. Fixes CVE-2026-109518. Fetched from the Delphix
		# develop apt mirror (noble-updates/noble-security), which already carries
		# this fix.
		"apt_2.8.4ubuntu0.1_amd64.deb ad2ea7f107f250ba88b0bfdba31812a341e3247589647aa2b03b9dc4e8abf8ed"
		"libapt-pkg6.0t64_2.8.4ubuntu0.1_amd64.deb a50f3e68a793f90b05f44a4b5f2f59f3ec7687e39b5d8bbd1da44c84671fa3d6"

		# USN-9065-1 (DLPX-101074): backport glibc 2.39-0ubuntu8.12 to the
		# patch-track appliance. Fixes CVE-2026-18374, -84243, -8674, -86805,
		# -89092, -95818, -97399. Fetched from the Delphix develop apt mirror
		# (noble-updates/noble-security), which already carries this fix.
		"libc6_2.39-0ubuntu8.12_amd64.deb d821b41fc59cb4978ecd53bc83e5c964ac15d305c8d2ac4c8a35aebe55010fb9"
		"nscd_2.39-0ubuntu8.12_amd64.deb 2b627b3e867f5c5b0affbcef1310ee41a77c978685049084beb837b4b57ba945"
		"locales_2.39-0ubuntu8.12_all.deb 0047f997c3799818514d1d08fece7cf2614a61e5505678bcf0c9558587a85d1d"
		"libc-bin_2.39-0ubuntu8.12_amd64.deb 22f0393621e72ed1b53d228ee332180269182b5445761c7d7b74f5cba75a1dd6"
		"libc6-dev_2.39-0ubuntu8.12_amd64.deb d81dd6dc9d515762cc93f338efa6219252acf3e2e87b5b89dd7dc517741e6eed"
		"libc-dev-bin_2.39-0ubuntu8.12_amd64.deb 74ac21dab2a0a6524a2cf9de623adf1bb1f7d9b672e6b0f70adec0c40452bae3"

		# USN-8997-1 (DLPX-101072): backport net-snmp 5.9.4+dfsg-1.1ubuntu3.3 to the
		# patch-track appliance. Fixes CVE-2026-89147. Fetched from the Delphix
		# develop apt mirror (noble-updates/noble-security), which already carries
		# this fix. Reused from the earlier DLPX-100379/DLPX-100380 attempt
		# (PRs #427/#428, closed unmerged) -- these six objects were already
		# uploaded to Artifactory under that attempt.
		"snmpd_5.9.4+dfsg-1.1ubuntu3.3_amd64.deb a90b335dc3343eb65b46fa386e788afc58f1fe0a757194c16ce3130c6ef3a512"
		"snmp_5.9.4+dfsg-1.1ubuntu3.3_amd64.deb 6af9975173b45b7521dfb4195e69f7adef945ae26faea66733d1eb47392615ea"
		"snmptrapd_5.9.4+dfsg-1.1ubuntu3.3_amd64.deb 473c5d3db3e026020276bc2b416427dddf0e717d7bbd48d5dab2ee9778371067"
		"libsnmp40t64_5.9.4+dfsg-1.1ubuntu3.3_amd64.deb be208ec5ce5e2de4a8a96eff62ebdf70a836e8e51aaf315b6ca2874b00949775"
		"libsnmp-base_5.9.4+dfsg-1.1ubuntu3.3_all.deb 8a68afbc15eee7165905af57dddf1163ee7b29a653e305c16686096fc1d22c06"
		"libnetsnmptrapd40t64_5.9.4+dfsg-1.1ubuntu3.3_amd64.deb 66581218cb48054e389bf852501eb6c7cf7118a5fe9bca003447f5b3894ae4ba"

		# USN-9009-1 (DLPX-101069): backport openjdk-8 8u512-b09~us1-0ubuntu1~24.04.1 to
		# the patch-track appliance. Fixes 37 CVEs, including CVE-2026-114820, CVE-2026-91463
		# and CVE-2026-91464 (full list in the Jira ticket). Fetched from the Delphix develop
		# apt mirror (noble-updates/noble-security), which already carries this fix.
		"openjdk-8-jre-headless_8u512-b09~us1-0ubuntu1~24.04.1_amd64.deb 88df804828a287946386738b2f0ed064512339b629c79324065eb945ba08455d"
		"openjdk-8-jdk-headless_8u512-b09~us1-0ubuntu1~24.04.1_amd64.deb d65d88d47ecb0dfca3957f7ce5749a6b2052b27680f1ad2b5c7b5303d7688038"

		# USN-8751-2 (DLPX-101070): backport urwid 2.6.10-1ubuntu0.1 to the
		# patch-track appliance. Fixes CVE-2026-9323. Fetched from the Ubuntu
		# noble-security archive (not yet in the Delphix develop apt mirror snapshot).
		"python3-urwid_2.6.10-1ubuntu0.1_amd64.deb 4f28f7170fa04c11092e2edd397a9be8baa0e1c8d86eeee39b7d183c39144c84"

		# USN-9006-1 (DLPX-101073): backport perl 5.38.2-3.2ubuntu0.7 to the
		# patch-track appliance. Fixes CVE-2026-82560. Fetched from the Delphix
		# develop apt mirror (noble-updates/noble-security), which already carries
		# this fix. These four are the whole pinned set: libperl-dev and
		# perl-debug are the only packages needing perl at an exact version,
		# and neither is installed on any appliance variant.
		"perl_5.38.2-3.2ubuntu0.7_amd64.deb 5e95eaa0db06b3eb4c669c033a6a9347f47c2923c8fd1297c7d9c553c4f8d153"
		"perl-base_5.38.2-3.2ubuntu0.7_amd64.deb 38045b6be63d521ab389b2fe619f0d22ad0582191605e6108a4c51b452090265"
		"perl-modules-5.38_5.38.2-3.2ubuntu0.7_all.deb 8d2652aa897458aa2482be38d1d0fb26745e87450ab5b620b33180ab0078190c"
		"libperl5.38t64_5.38.2-3.2ubuntu0.7_amd64.deb 134f2d9341d97b8a3582df4d646f8da19d505aa75eb42e67cefb7570c42be7cc"
		# USN-9188-1 (DLPX-101534): backport python-oauthlib 3.2.2-1ubuntu0.1 to the
		# patch-track appliance. Fixes 4 CVEs, including CVE-2026-118669, CVE-2026-49264, CVE-2026-49265
		# (full list in the Jira ticket).
		# Fetched from the Delphix develop apt mirror (noble-updates/noble-security),
		# which already carries this fix.
		"python3-oauthlib_3.2.2-1ubuntu0.1_all.deb a21f8d0e84184f813972216ae8031ae8dcf4e1f2aad9868d431e34eae88fd046"
		# USN-9196-1 (DLPX-101535): backport expat 2.6.1-2ubuntu0.8 to the
		# patch-track appliance. Fixes 10 CVEs, including CVE-2026-102633, CVE-2026-113351, CVE-2026-115506
		# (full list in the Jira ticket).
		# Fetched from the Delphix develop apt mirror (noble-updates/noble-security),
		# which already carries this fix.
		"libexpat1_2.6.1-2ubuntu0.8_amd64.deb 2f602b6436fc3364c17cdc185c9108f8a7ed223577966bac300a4dc3a2291417"
		# USN-9182-1 (DLPX-101539): backport nginx 1.24.0-2ubuntu7.21 to the
		# patch-track appliance. Fixes CVE-2026-118899, CVE-2026-123640, CVE-2026-125283.
		# Fetched from the Delphix develop apt mirror (noble-updates/noble-security),
		# which already carries this fix.
		"nginx_1.24.0-2ubuntu7.21_amd64.deb c125a2ad6bfd25b6fdf92e3534a3facbf35180e05a054dcb84f68b63fc38227e"
		"nginx-common_1.24.0-2ubuntu7.21_all.deb 4176112bca331776560304ced6f6e6ca36fee2818a834d6ccdf79c6c58ed5e28"
		# USN-9205-1 (DLPX-101538): backport tiff 4.5.1+git230720-4ubuntu2.7 to the
		# patch-track appliance. Fixes CVE-2026-12912, CVE-2026-4775.
		# Fetched from the Delphix develop apt mirror (noble-updates/noble-security),
		# which already carries this fix.
		"libtiff6_4.5.1+git230720-4ubuntu2.7_amd64.deb dfe7b0f947c08295b57fb8115dac4a322ae738b9680fa522eacb216399ef0ade"
		# USN-9200-1 (DLPX-101540): backport elfutils 0.190-1.1ubuntu0.2 to the
		# patch-track appliance. Fixes CVE-2025-1352, CVE-2025-1376.
		# Fetched from the Delphix develop apt mirror (noble-updates/noble-security),
		# which already carries this fix.
		"libelf1t64_0.190-1.1ubuntu0.2_amd64.deb 5c801e4dcaa377b8d122f55551d9a1b846c75f126608ab053636c1472b44a008"
		"libdebuginfod-common_0.190-1.1ubuntu0.2_all.deb 76ad09cbbf43b8d99455f61317025292aac814cd04fe1bf492773423ea504454"
		"libasm1t64_0.190-1.1ubuntu0.2_amd64.deb ee22b6ca6b221ec5e83211f56c5193bce27d6d226316823a63ed54ae7804de1d"
		"elfutils_0.190-1.1ubuntu0.2_amd64.deb b46deb96aaeb57bcc859eacb0c4d6f296aa2f051f15aabda04e3e95766788471"
		"libdebuginfod1t64_0.190-1.1ubuntu0.2_amd64.deb 8425f730ac53f15b75885a81ad8c9cee75585bcac18c5b5bc955315a87ca3fd4"
		"libdw1t64_0.190-1.1ubuntu0.2_amd64.deb c800c13afd056e8338c0cc56f8b74fd48174d75758fb7c1bb97046b4fd9f3cdb"
		"libelf-dev_0.190-1.1ubuntu0.2_amd64.deb fddd7d143ef90c8d146019828d328936f253f363cb0671f5ea0dccd90fb05c11"
		# USN-9213-1 (DLPX-101541): backport libxi 2:1.8.1-1ubuntu0.1 to the
		# patch-track appliance. Fixes 4 CVEs, including CVE-2026-109089, CVE-2026-109090, CVE-2026-93542
		# (full list in the Jira ticket).
		# Fetched from the Delphix develop apt mirror (noble-updates/noble-security),
		# which already carries this fix.
		"libxi6_2%3a1.8.1-1ubuntu0.1_amd64.deb 6838f80980571efd51abd1a7b0f84c5d466c7a57b32bc98dd4b1801b2c358173"
		# USN-9203-1 (DLPX-101542): backport libpcap 1.10.4-4.1ubuntu3.2 to the
		# patch-track appliance. Fixes 7 CVEs, including CVE-2025-11961, CVE-2026-18238, CVE-2026-18313
		# (full list in the Jira ticket).
		# Fetched from the Delphix develop apt mirror (noble-updates/noble-security),
		# which already carries this fix.
		"libpcap0.8t64_1.10.4-4.1ubuntu3.2_amd64.deb c32a0c195100875512e643494f413048e38bbc621b22ca66a0339443ee22fe8c"
		# USN-9217-1 (DLPX-101544): backport rsyslog 8.2312.0-3ubuntu9.6 to the
		# patch-track appliance. Fixes CVE-2026-129833, CVE-2026-129837.
		# Fetched from the Delphix develop apt mirror (noble-updates/noble-security),
		# which already carries this fix.
		"rsyslog_8.2312.0-3ubuntu9.6_amd64.deb d5ad5e99d3aea0840e2e28f0838ad3778caae6801eef70c92f3b7553b9a32051"
		# USN-9181-1 (DLPX-101545): backport openjdk-8 8u514-b01~us1-0ubuntu1~24.04.1 to the
		# patch-track appliance. Fixes 5 CVEs, including CVE-2026-114939, CVE-2026-114940, CVE-2026-114943
		# (full list in the Jira ticket).
		# Fetched from the Delphix develop apt mirror (noble-updates/noble-security),
		# which already carries this fix.
		"openjdk-8-jre-headless_8u514-b01~us1-0ubuntu1~24.04.1_amd64.deb e08fc858980ccd8e051e95a62bdb67698ef17ef4acc6182f0a2bd74af4476efd"
		"openjdk-8-jdk-headless_8u514-b01~us1-0ubuntu1~24.04.1_amd64.deb 9b6321bda8187d397ff96c63dff2b1c041a11ce77f37dca6daee9245c870a380"
		# USN-9194-1 (DLPX-101532): backport libxrender 1:0.9.10-1.1ubuntu0.1 to the
		# patch-track appliance. Fixes CVE-2016-7949, CVE-2016-7950, CVE-2026-88807.
		# Fetched from the Delphix develop apt mirror (noble-updates/noble-security),
		# which already carries this fix.
		"libxrender1_1%3a0.9.10-1.1ubuntu0.1_amd64.deb 6dfbda7f30bc5c77515622aed7b24e44e38a3c6a317d981894ab1eaafe55bd39"
		# USN-9222-1 (DLPX-101533): backport rsync 3.2.8-0ubuntu0.24.04.1 to the
		# patch-track appliance. Fixes 34 CVEs, including CVE-2026-119741, CVE-2026-53783, CVE-2026-53784
		# (full list in the Jira ticket).
		# Fetched from the Delphix develop apt mirror (noble-updates/noble-security),
		# which already carries this fix.
		"rsync_3.2.8-0ubuntu0.24.04.1_amd64.deb 1e9ad73ae2d3b03274584eb720a4d84892b1ee357e28caa176a8f2d1685f26f4"
		# USN-9202-1 (DLPX-101536): backport krb5 1.20.1-6ubuntu2.12 to the
		# patch-track appliance. Fixes 19 CVEs, including CVE-2026-107364, CVE-2026-107708, CVE-2026-107778
		# (full list in the Jira ticket).
		# Fetched from the Delphix develop apt mirror (noble-updates/noble-security),
		# which already carries this fix.
		"libkadm5clnt-mit12_1.20.1-6ubuntu2.12_amd64.deb ec76e695e365fff8e950966af4a8301f87f7665d9156195c70dd120a4c955ca4"
		"libk5crypto3_1.20.1-6ubuntu2.12_amd64.deb 418e89e180a4869997c1e67c3a60c0288e47ff2c86da64a48acc6a2ae87a1622"
		"libgssapi-krb5-2_1.20.1-6ubuntu2.12_amd64.deb c55fd903e1906f38fc9ccf7ecc4f1f38c72a9a417ae2a4642cdcbfd53b3b7677"
		"libkdb5-10t64_1.20.1-6ubuntu2.12_amd64.deb 0b6bddf8fb6854d78b05dad98368c87a39b6eaf9d890edfddee0c4f1d67b0766"
		"libkrb5-3_1.20.1-6ubuntu2.12_amd64.deb 54b88e9bb6a98d6f4792948d6d87a1fdcfbcfef2b98498b59d71208c3cdf2c66"
		"libkadm5srv-mit12_1.20.1-6ubuntu2.12_amd64.deb d52e74f8d6b9c72cba73962359378b8247769a88673dc81b75230dca0efe2663"
		"libgssrpc4t64_1.20.1-6ubuntu2.12_amd64.deb 08a7d6f58f4a31dc5049a37caf394172895224d677611300d781209ecf7d6fdf"
		"krb5-user_1.20.1-6ubuntu2.12_amd64.deb 60ab4059aa14c7eddd5c5214c55e580c4709cd1bb0bfe6b8efd435625f8ddf7a"
		"libkrb5support0_1.20.1-6ubuntu2.12_amd64.deb f13093e6ef78a4af392ae67106a329783b2703fa51b5b32d25f7ec335fc15f76"
		# USN-9214-1 (DLPX-101537): backport binutils 2.42-4ubuntu2.11 to the
		# patch-track appliance. Fixes 19 CVEs, including CVE-2019-1010204, CVE-2022-27943, CVE-2022-48064
		# (full list in the Jira ticket).
		# Fetched from the Delphix develop apt mirror (noble-updates/noble-security),
		# which already carries this fix.
		"binutils-x86-64-linux-gnu_2.42-4ubuntu2.11_amd64.deb 693b6f0278e4627105579535c3ecb6d2594d7b89c25cd2946d499c575a319acb"
		"libctf-nobfd0_2.42-4ubuntu2.11_amd64.deb 989d5582b6aa676c0294e57f5ce2eb5fec5b015af9c487596ba67227deda49ac"
		"binutils-common_2.42-4ubuntu2.11_amd64.deb 8f1c43b47462f3afcf2d68fe444ecbe301272aac76139442204f5afd2ca48f54"
		"libbinutils_2.42-4ubuntu2.11_amd64.deb db89b9cbe748872d98619c7b24adcf5c4ec2ea71f10e4695c2d0ffef7c52412b"
		"binutils_2.42-4ubuntu2.11_amd64.deb 79ca084c77df63e9b4508ca3d92764231115540c0ca4e288a30f0f203807ead3"
		"libctf0_2.42-4ubuntu2.11_amd64.deb d2b4a3a616f6e2ab84746c3d4cae97a01155121337a830807594f515fccffc70"
		"libgprofng0_2.42-4ubuntu2.11_amd64.deb 2c11ce1f8344de57a86e8a351fa74984d53b426486bb14b93420d5aa8ac0e4b0"
		"libsframe1_2.42-4ubuntu2.11_amd64.deb e0bde78ba820853f76a9a7a8748ba8442f35b7d777a6a37c1bf29cbf203fefc0"
		# USN-9187-1 (DLPX-101543): backport libssh 0.10.6-2ubuntu0.6 to the
		# patch-track appliance. Fixes 5 CVEs, including CVE-2026-59843, CVE-2026-59846, CVE-2026-59847
		# (full list in the Jira ticket).
		# Fetched from the Delphix develop apt mirror (noble-updates/noble-security),
		# which already carries this fix.
		"libssh-4_0.10.6-2ubuntu0.6_amd64.deb f9b019abe7ccae2d618108305f2f14eec8e52377623cbee1bcb11494a93156e2"
		"libssh-gcrypt-4_0.10.6-2ubuntu0.6_amd64.deb f998ccd748fa6e5a5c22304f33802c095e81c66bc5a7560b07c9046fe9770168"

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
