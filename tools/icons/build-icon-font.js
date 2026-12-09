/**
 * Rebuild the Box custom icon font BoxIcons.ttf and generated icon data.
 *
 * The generated Dart constants retain the ZulipIcons namespace for
 * compatibility with retained messaging components.
 */
const fs = require('fs');
const os = require('os');
const path = require('path');
const webfontsGenerator = require('@vusion/webfonts-generator');

const rootDir = path.dirname(path.dirname(__dirname));
const fontName = 'Box Icons';
const fontFileBaseName = 'BoxIcons';
const srcDir = path.join(rootDir, 'assets', 'icons');
const destDir = srcDir;
const dataOutputFile = path.join(rootDir, 'lib', 'widgets', 'icons.dart');

async function main() {
  const iconFiles = fs.readdirSync(srcDir)
    .filter(name => name.endsWith('.svg'))
    .map(name => path.join(srcDir, name))
    .sort();
  const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'build-icon-font-'));
  const codepoints = {};

  await new Promise((resolve, reject) =>
    webfontsGenerator({
      dest: tmpDir, codepoints, fontName, files: iconFiles,
      types: ['ttf'], css: false,
    }, err => (err ? reject(err) : resolve())),
  );

  fs.copyFileSync(
    path.join(tmpDir, `${fontName}.ttf`),
    path.join(destDir, `${fontFileBaseName}.ttf`),
  );

  const template = fs.readFileSync(dataOutputFile, 'utf8');
  const directionalIcons = require(path.join(srcDir, 'directional_icons.js'));
  const generated = Object.entries(codepoints).map(([name, codepoint]) => {
    const params = [`fontFamily: "${fontName}"`];
    if (directionalIcons.includes(name)) params.push('matchTextDirection: true');
    return `

  /// The Box custom icon "${name}".
  static const IconData ${name} = IconData(0x${codepoint.toString(16)}, ${params.join(', ')});
`;
  }).join('');

  const output = template.replace(
    RegExp('(?<=^\\s*// BEGIN GENERATED ICON DATA\\s*\\n).*?(?=^\\s*// END GENERATED ICON DATA\\s*$)', 'ms'),
    generated,
  );
  fs.writeFileSync(dataOutputFile, output);
  fs.rmSync(tmpDir, { recursive: true });
}
main();
