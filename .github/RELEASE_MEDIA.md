# Release images

The [gallery index](../.previews/README.md) lists ten 1600 × 900 PNGs.
Use the [CurseForge description](CURSEFORGE.md) and upload the numbered PNGs
in order to the project gallery. Use the bold gallery titles as image names.
Each image is below 2 MB. The gallery and description are separate from the
release workflow that uploads the addon ZIP.

To rebuild locally, place the ten original numbered captures in
`work/showcase-source` using the gallery filenames. Run
`./work/build_showcase.ps1` from the repository root in PowerShell 7 on Windows.
Open `dist/showcase/index.html` to review the images before copying them to `.previews`
and `.github`. Only the numbered gallery PNGs belong in `.previews` alongside
the index. Keep the originals private. The cover uses captures 02 and 03,
and page 06 uses theme assets to avoid showing player names or guild chat.
Capture the updated Quick Links sidebar next time you replace 01 and 08.

[WowUp Hub](https://wowup.io/guide/wowup/hub) reads `.previews` from the source of a release when it processes that
release. Commit changes before tagging the next release.

The release ZIP contains the addon and its user documentation. The .previews
gallery stays in the repository and is not installed in game.

Upload the [1280 × 640 social preview](social-preview.png) in the GitHub
repository’s [Social preview setting](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/customizing-your-repositorys-social-media-preview). WowUp Hub uses this image as its project artwork.
