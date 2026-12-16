### 4.6.1





feature: add mulle-project-header-comment to audit and repair source headers

* new `mulle-project-header-comment` tool audits and repairs copyright and license headers across repositories
* auto-detects the license family per repository (BSD-3, BSD-2, MIT, Apache-2.0, zlib) from existing headers, falling back to LICENSE/COPYING
* commands `audit`, `check`, `fix`, `licenses` and `print`; supports `--dry-run`/`--diff`, `--force`, `--format csv` and per-repo overrides
* skips generated files, data blobs, tests and vendored sources by default, leaving foreign-licensed files untouched unless forced
* `mulle-project-sourcetree-doctor` now accepts `latest-`<epoch>`` channel tags (e.g. `latest-0.30`, `latest-4`) as valid "latest" tags
* `mulle-project-all` now fails immediately with "No command to execute" when invoked without a command




  channel is coherent across the release set



feature: add --previous-release-tag to mulle-project-release-entry

### 4.5.2


* `can_push` now correctly allows pushing branches that don't yet exist on the remote
* missing .mulle/etc/project folder message downgraded from warning to verbose

* convenient --from x --until x coded to pinpoint single repo

### 4.5.1


* `can_push` now correctly allows pushing branches that don't yet exist on the remote
* missing .mulle/etc/project folder message downgraded from warning to verbose

* convenient --from x --until x coded to pinpoint single repo
