# GetPatched / libdbi-perl

Perl Database Interface (DBI), a common interface between Perl programs and database drivers.

[Upstream](https://github.com/perl5-dbi/dbi) · [Manifest](package-manifest.json) · [Package CI](https://github.com/getpatched/packaging-libdbi-perl/actions/workflows/package-ci.yml)

**CI baseline** · No security fix selected or release requested. See [patch metadata](patches/metadata.json).

| Userspace | Vendor source | Binaries | Maintained branch | Test |
| --- | --- | --- | --- | --- |
| [ubuntu-focal-amd64](targets/ubuntu/focal-amd64.json) | 1.643-1ubuntu0.1 | libdbi-perl | getpatched/focal | [Smoke](ci/ubuntu-focal-amd64/smoke.sh) · [Compatibility](ci/ubuntu-focal-amd64/compatibility.sh) |

The linked target files pin archive inputs and checksums. Container tests share the runner kernel.
There is no kernel support claim. Check the CI logs for distribution tests, extra upstream suites,
installed-package checks, signed source retrieval and paired scan evidence.

See the [maintainer handbook](https://github.com/getpatched/docs) before adding patches or requesting publication.
[MIT](LICENSE) covers GetPatched contributions. Preserve [third-party notices](LICENSES/).
