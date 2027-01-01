# Transferring settings to ForeverSuite 2.0

Exit WoW completely. Back up the entire `WTF` folder and the existing addon folders together. Keep these files private. Replace the four addon folders with clean copies from the verified ZIP. Move older test addons outside `AddOns`. Never load two versions at once.

## Upgrading from 1.0.30

Leave the existing `ForeverSuite.lua` files in place. FS2 uses `ForeverSuiteDB`, `ForeverSuiteStock` and `ForeverSuiteHub` for the account and `ForeverSuiteGuideDB` for each character. No script is needed.

After logging in, check your profiles, protected items, stock, guide progress and personal lists. If a list is full, the profile backup retains the entries that did not fit. Free up space before running `/fs restore lists`.

## Optional transfer from a separate test installation

WoW loads saved variables by addon name. Use the following procedure before your first login if you want to carry over settings from a separate test addon. Use Python 3.12 and trusted copies of your own files. Keep WoW closed throughout the transfer.

1. Outside WoW and Git, create an empty private folder for each account and a separate one for each realm and character combination. From the corresponding `SavedVariables` folder, copy **ForeverSuite.lua** as **current.lua** and **ForeverSuiteBeta.lua** as **test.lua**. Omit the first file only if it really is absent. If the second file is missing, skip that folder. Keep accounts and characters separate.
2. Run the check for that folder from the repository root. Without `--prepare`, the tool reports the available groups and conflicts without writing files. For every conflict choose exactly one option, `--keep` for the current data or `--take` for the test data. If unsure, keep the current data. Each choice covers the entire group, including **all profiles** in `DB`. The tool copies groups present in only one file and never merges records within a group.
3. Add `--prepare` only after reviewing the choices. The examples below assume exactly two account conflicts (`DB` and `Hub`) and a separate character conflict (`GuideDB`). Adjust your paths and choices to match the check results. `Stock` is a separate account group. If there are no conflicts, add only `--prepare` to the check command.

   ```powershell
   python work/migrate_settings.py account D:\FS-private\account --wow-closed
   python work/migrate_settings.py account D:\FS-private\account --wow-closed --prepare --keep DB --take Hub
   python work/migrate_settings.py character D:\FS-private\realm-character --wow-closed
   python work/migrate_settings.py character D:\FS-private\realm-character --wow-closed --prepare --keep GuideDB
   ```

   Stop if you see an error or an unknown schema. Never change a schema number to force a transfer.
4. In `review`, check the input backups, the proposed `ForeverSuite.lua` and `checksums.json`. Compare each copy with its recorded hash using `Get-FileHash -Algorithm SHA256`. Repeat the same preparation command to verify the result. If the proposal has changed, start in a fresh private folder.
5. Confirm that WoW is still closed and the original files have not changed since the backup. Keep both originals separately. Only after verification, copy **just the proposed file** to the matching `SavedVariables` folder as `ForeverSuite.lua`. This replaces the current file.
6. Verify each character in WoW, then reload and log in again. **Check automatic selling and other automation before visiting a vendor.** If anything is wrong, close WoW and restore the matching addon folders and `WTF` backup together.
