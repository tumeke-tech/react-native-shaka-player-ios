/**
 * React Native SwiftPM autolinking plugin for RNShakaPlayer.
 *
 * Runs on `npx react-native spm add` / `update` and on the Xcode
 * "Sync SPM Autolinking" build phase. CocoaPods does the same work from the
 * podspec:
 *   1. Downloads Shaka Player Embedded and builds apple/*.xcframework
 *      (scripts/install_shaka_framework.rb; skipped when they exist).
 *   2. Links this package into <outputDir>/plugin-libs/RNShakaPlayer, so the
 *      relative React Native paths in Package.swift resolve.
 */

'use strict';

const {execFileSync} = require('node:child_process');
const fs = require('node:fs');
const path = require('node:path');

const PACKAGE_NAME = 'RNShakaPlayer';
const FRAMEWORKS = [
  'ShakaPlayerEmbedded.xcframework',
  'ShakaPlayerEmbedded.FFmpeg.xcframework',
];

function frameworksPresent(appleDir) {
  return FRAMEWORKS.every(name =>
    fs.existsSync(path.join(appleDir, name, 'Info.plist')),
  );
}

module.exports = function rnShakaPlayerAutolinkingPlugin(context) {
  const libRoot = path.resolve(__dirname, '..');
  const appleDir = path.join(libRoot, 'apple');

  if (!frameworksPresent(appleDir)) {
    execFileSync(
      'ruby',
      [path.join(libRoot, 'scripts', 'install_shaka_framework.rb')],
      {stdio: 'inherit'},
    );
    if (!frameworksPresent(appleDir)) {
      throw new Error(
        `[RNShakaPlayer] Shaka Player frameworks are missing in ${appleDir}. ` +
          'Run `ruby scripts/install_shaka_framework.rb` in the package and check its output.',
      );
    }
  }

  const aliasDir = path.join(context.outputDir, 'plugin-libs');
  const aliasPath = path.join(aliasDir, PACKAGE_NAME);
  fs.mkdirSync(aliasDir, {recursive: true});
  let currentTarget = null;
  try {
    currentTarget = fs.readlinkSync(aliasPath);
  } catch (e) {}
  if (currentTarget !== libRoot) {
    fs.rmSync(aliasPath, {recursive: true, force: true});
    fs.symlinkSync(libRoot, aliasPath, 'dir');
  }

  return {
    packageDependencies: [
      {name: PACKAGE_NAME, path: `plugin-libs/${PACKAGE_NAME}`},
    ],
    productDependencies: [{name: PACKAGE_NAME, package: PACKAGE_NAME}],
    watchPaths: [path.join(libRoot, 'Package.swift')],
  };
};
