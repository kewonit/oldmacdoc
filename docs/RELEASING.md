# Releasing

This page describes how to build, sign, and publish a release of OldMacDoc.

A release contains the following:

- A universal app, signed with the Developer ID, notarized, and stapled.
- A notarized DMG.
- A Sparkle update: a zip file and an appcast that includes the release notes.

The release is published on GitHub Releases. Installed copies check the appcast at `https://github.com/kewonit/oldmacdoc/releases/latest/download/appcast.xml` once a day.

## Before you begin

Complete these steps once on each Mac that you release from.

1. Store a notarytool profile for team 55W3P96VL4. The command asks for an app-specific password, which you create at appleid.apple.com.

   ```sh
   xcrun notarytool store-credentials oldmacdoc-notary --apple-id <your Apple ID> --team-id 55W3P96VL4
   ```

1. Back up the update signing key. The private key is in your login keychain, under the account `com.kewonit.oldmacdoc`. The public key is `SUPublicEDKey` in `project.yml`. Installed copies refuse any update that isn't signed with this key, so keep the backup somewhere safe.

   ```sh
   build/spm/artifacts/sparkle/Sparkle/bin/generate_keys --account com.kewonit.oldmacdoc -x oldmacdoc-sparkle-key.txt
   ```

   `scripts/release.sh` stops if the key in the keychain doesn't match `SUPublicEDKey`.

## Publish a release

1. In `CHANGELOG.md`, write the release notes under `## <version>`. The notes are used for the update and for the GitHub release.
1. Run the release script:

   ```sh
   PUBLISH=1 scripts/release.sh <version>
   ```

   The script does the following:

   - Builds a universal archive. The build number comes from the version, so it always increases. For example, version 1.2.3 is build 10203.
   - Signs the app with the Developer ID, and then notarizes and staples it.
   - Runs `scripts/dmg/build.sh` to make the DMG. The DMG window shows the app and the Applications folder on the glass shelf, laid out by `dmgbuild`. `dmgbuild` is installed by hash from `scripts/dmg/requirements.txt` into `build/`, and installed again when that file changes. The script checks the app inside the image, and then signs and notarizes the image.
   - Makes the Sparkle zip file and an appcast. The appcast contains only this version, with the notes embedded and no delta updates.
   - Uploads `OldMacDoc-<version>.dmg`, `OldMacDoc.dmg`, the zip file, and `appcast.xml` as a draft release named `v<version>`. The website's download link points to `OldMacDoc.dmg`.

1. Review the draft release, and then publish it:

   ```sh
   gh release edit v<version> --draft=false
   ```

   The appcast and the zip file go live at the same time.

1. Verify the release:

   - Check that this command finds the appcast:

     ```sh
     curl -sI https://github.com/kewonit/oldmacdoc/releases/latest/download/appcast.xml
     ```

   - Check that the website's **Download** button downloads the DMG, and that the DMG opens with no warnings.
   - Check that an installed older version offers the update and installs it. Apple's Dock appears briefly while OldMacDoc restarts, and then it's parked again.

## Test an update before you publish

To test the update process, build two lower versions from the release commit, serve an appcast locally, and point the older version at it. Sparkle accepts a plain `http://127.0.0.1` feed because the updates are signed.

```sh
BIN=build/spm/artifacts/sparkle/Sparkle/bin; T=build/update-test
for vb in "0.9.0 90" "0.9.1 91"; do set -- $vb
  xcodebuild -project OldMacDoc.xcodeproj -scheme OldMacDoc -configuration Release -clonedSourcePackagesDirPath build/spm \
    -archivePath $T/$1/OldMacDoc.xcarchive MARKETING_VERSION=$1 CURRENT_PROJECT_VERSION=$2 -quiet archive
  xcodebuild -exportArchive -archivePath $T/$1/OldMacDoc.xcarchive -exportPath $T/$1 -exportOptionsPlist scripts/ExportOptions.plist -quiet
done
mkdir -p $T/feed && ditto -c -k --sequesterRsrc --keepParent $T/0.9.1/OldMacDoc.app $T/feed/OldMacDoc-0.9.1.zip
printf -- '- Test update\n' > $T/feed/OldMacDoc-0.9.1.md
$BIN/generate_appcast --account com.kewonit.oldmacdoc --download-url-prefix http://127.0.0.1:8765/ --embed-release-notes --maximum-deltas 0 $T/feed
python3 -m http.server 8765 --bind 127.0.0.1 --directory $T/feed &
ditto $T/0.9.0/OldMacDoc.app /Applications/OldMacDoc.app
defaults write com.kewonit.oldmacdoc SUFeedURL http://127.0.0.1:8765/appcast.xml
defaults delete com.kewonit.oldmacdoc SULastCheckTime 2>/dev/null; open /Applications/OldMacDoc.app
```

Install the update and let the app relaunch. Then check the following:

- The About window shows version 0.9.1 (91).
- Apple's Dock is parked again. `defaults read com.apple.dock autohide-delay` returns `100000`.

When you finish, remove the feed override:

```sh
defaults delete com.kewonit.oldmacdoc SUFeedURL
```

## Rebuild the DMG of a published release

To change only the disk image of a published release, such as its window layout, rebuild the DMG around the same notarized app. The update zip file and the appcast don't change.

```sh
scripts/dmg/build.sh build/release/<version>/export/OldMacDoc.app build/release/<version>/OldMacDoc-<version>.dmg
cp build/release/<version>/OldMacDoc-<version>.dmg build/release/<version>/OldMacDoc.dmg
gh release upload v<version> --clobber build/release/<version>/OldMacDoc-<version>.dmg build/release/<version>/OldMacDoc.dmg
```
