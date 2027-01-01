# Releasing ForeverSuite 2.0 on GitHub

[Stable version 2.0.0](https://github.com/Bovahkiin/ForeverSuite/releases/tag/v2.0.0) shipped for WoW Forever, interface 16001. This checklist uses 2.0.0 as an example. Choose a new version for each release and update the commands accordingly.

## Before the next release

- [ ] Verify the base commit and review the full diff against the current default branch. Preserve the roadmap, historical tags and releases. The builder reads only the four packs under `work/Overhaul/Interface/AddOns`.
- [ ] Check existing tags, releases and drafts. Use each version number once. Update all four TOCs, the builder and the release notes together.
- [ ] From the repository root, run these checks with Python 3.12, the packages in `work/requirements-ci.txt`, Lua 5.1 and Luacheck.

```sh
python -B work/build_github_release.py --check
python -B work/check_release_pipeline.py
python -B work/check_removed_features.py --strict
lua5.1 work/validate_talents.lua
luacheck work/Overhaul/Interface/AddOns
python -B work/build_github_release.py
```

The last command builds and tests the ZIP, then copies it to `dist/fs2-2.0.0/` alongside its SHA-256 checksum, release notes and `release-info.json`. In that directory, run `sha256sum -c ForeverSuite-2.0.0-forever.sha256`. Expect exactly four folders, `ForeverSuite`, `ForeverSuite_GearData`, `ForeverSuite_ProfessionData` and `ForeverSuite_GuideData`. The three data packs load on demand. Check that the Guide Data license and attribution are included.

## In-game acceptance

- [ ] Use a separate WoW test installation. Check login, `/fs`, reload and [settings transfer](SETTINGS_TRANSFER.md) with multiple characters and both previous storage formats. Verify that only one version loads.
- [ ] Test imports with and without consent and after a new preview. Use disposable items only. Verify keep rules, stock reserves, repair costs and restocking. Test full lists and Undo.
- [ ] Switch profiles before, during and after combat. Enable third-party bag and nameplate addons. Check **Disable all modules** after a reload. Test secure buttons and inspect `/fs errors` and the taint logs.
- [ ] Measure FPS and memory with the same settings solo, in a dungeon and in a raid. Check map tiles, zoom and pins at several resolutions and UI scales.

## GitHub Actions

- [ ] With approval, run CI on the intended commit. Both test groups A and B must pass. Check that GitHub token permissions allow a pull request from `update/talent-data`. The monthly talent job runs on the first day of each month at 06:00 UTC. A failed fetch, missing guide or catalog downgrade stops the update. Review guide ID changes manually. Never reuse an ID for a different talent allocation.
- [ ] Only after approval, run **Build ForeverSuite Release** on the default branch with **publish** off. Check the draft, commit, ZIP, checksum and notes. Confirm the new version tag and verify that the prerelease box is unchecked. Publish the reviewed draft through Releases. A second dispatch with the same tag is rejected.
- [ ] After publication, download the GitHub asset and verify its checksum. ZIP timestamps can differ across builds. Check the folder names and all loadable files. A draft must never trigger distribution or announcements. Confirm that the previous stable release remains available.
- [ ] Check account data and each character's GuideDB before and after reload. Test restoring a backup and rejecting a transfer with a newer schema.
- [ ] Before publishing, verify CurseForge project `1807261`, WoW Forever type `88568`, `CURSEFORGE_WOW_VERSION` (default `1.60.1`), `CURSEFORGE_API_TOKEN` and `DISCORD_RELEASE_WEBHOOK`. Never log secret values. Keep the GitHub asset name `ForeverSuite-<version>-forever.zip`. Verify WowUp discovery through the existing distribution and the local `WOWUP_DATA` integration. There is no separate WowUp upload job. In automatic mode, the Discord workflow can mention everyone for versions ending in `.0`, including 2.0.0.

## Recovering historical source

Use a separate, empty destination to inspect a previous version. The [v1.0.30 tag](https://github.com/Bovahkiin/ForeverSuite/tree/v1.0.30) points to `8c421dbcd04532ddc16ad309ceadb0d360f35446`. The [v2.0.0 tag](https://github.com/Bovahkiin/ForeverSuite/tree/v2.0.0) at `53f8b426a86dab754bbd73d765adb5eef50fc63a` contains the complete source immediately before cleanup, including updated talent data.

```sh
git clone --branch v1.0.30 --single-branch https://github.com/Bovahkiin/ForeverSuite.git ForeverSuite-restore-1.0.30
git -C ForeverSuite-restore-1.0.30 rev-parse HEAD
```

If you need to undo the cleanup commit, use `git revert` on a separate review branch. Review the diff, build the four packs and compare the extracted contents with the current release before merging. Leave user data and the game installation untouched.
