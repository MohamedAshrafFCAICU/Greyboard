const path = require('path');
const rceditMod = require('rcedit');
const rcedit = typeof rceditMod === 'function' ? rceditMod : (rceditMod.rcedit || rceditMod.default);

exports.default = async function afterPack(context) {
  if (context.electronPlatformName !== 'win32') return;

  const exePath = path.join(context.appOutDir, `${context.packager.appInfo.productFilename}.exe`);
  const iconPath = path.join(__dirname, 'assets', 'icon.ico');

  await rcedit(exePath, {
    icon: iconPath,
    'version-string': {
      ProductName: 'Greyboard Desktop',
      FileDescription: 'Greyboard Protected Desktop Client',
      CompanyName: 'Greyboard LMS'
    }
  });
  console.log(`Embedded Greyboard (G) icon into ${exePath}`);
};
