const fs = require('fs');
const path = require('path');
const { withEntitlementsPlist, withInfoPlist, withXcodeProject } = require('expo/config-plugins');
const plist = require('@expo/plist');

/** prebuild 才產生 ios/，所有可維護來源保留在 modules/ 與這個 plugin。 */
module.exports = function withTownWidget(config) {
  const bundle = config.ios.bundleIdentifier;
  const group = `group.${bundle}.town`;
  const targetName = 'TownWidgetExtension';
  config = withEntitlementsPlist(config, (mod) => {
    mod.modResults['com.apple.security.application-groups'] = [...new Set([
      ...(mod.modResults['com.apple.security.application-groups'] || []), group,
    ])];
    return mod;
  });
  config = withInfoPlist(config, (mod) => {
    mod.modResults.TownWidgetAppGroup = group;
    return mod;
  });
  return withXcodeProject(config, (mod) => {
    const project = mod.modResults;
    const destination = path.join(mod.modRequest.platformProjectRoot, targetName);
    fs.mkdirSync(destination, { recursive: true });
    fs.copyFileSync(path.join(mod.modRequest.projectRoot, 'modules/town-widget/widget/TownWidget.swift'), path.join(destination, 'TownWidget.swift'));
    fs.writeFileSync(path.join(destination, `${targetName}-Info.plist`), plist.default.build({
      CFBundleDisplayName: '我們的小鎮', CFBundleIdentifier: '$(PRODUCT_BUNDLE_IDENTIFIER)',
      CFBundleName: '$(PRODUCT_NAME)', CFBundleExecutable: '$(EXECUTABLE_NAME)',
      CFBundlePackageType: 'XPC!', CFBundleShortVersionString: config.version,
      CFBundleVersion: config.ios.buildNumber || '1', TownWidgetAppGroup: group,
      UIAppFonts: ['Rubik_600SemiBold.ttf'],
      NSExtension: { NSExtensionPointIdentifier: 'com.apple.widgetkit-extension' },
    }));
    fs.writeFileSync(path.join(destination, `${targetName}.entitlements`), plist.default.build({
      'com.apple.security.application-groups': [group],
    }));
    // 重跑 prebuild 不重複新增 target 或嵌入階段。
    const existing = Object.values(project.pbxNativeTargetSection()).find((t) => typeof t === 'object' && t.name?.replaceAll('"', '') === targetName);
    if (existing) return mod;
    fs.copyFileSync(path.join(mod.modRequest.projectRoot, 'node_modules/@expo-google-fonts/rubik/600SemiBold/Rubik_600SemiBold.ttf'), path.join(destination, 'Rubik_600SemiBold.ttf'));
    const target = project.addTarget(targetName, 'app_extension', targetName, `${bundle}.townwidget`);
    const fileGroup = project.addPbxGroup([], targetName, targetName);
    project.addToPbxGroup(fileGroup.uuid, project.getFirstProject().firstProject.mainGroup);
    project.addBuildPhase([], 'PBXSourcesBuildPhase', 'Sources', target.uuid);
    project.addBuildPhase([], 'PBXResourcesBuildPhase', 'Resources', target.uuid);
    project.addSourceFile('TownWidget.swift', { target: target.uuid }, fileGroup.uuid);
    const font = project.addFile('Rubik_600SemiBold.ttf', fileGroup.uuid);
    font.uuid = project.generateUuid();
    font.target = target.uuid;
    project.addToPbxBuildFileSection(font);
    project.addToPbxResourcesBuildPhase(font);
    const list = project.pbxXCConfigurationList()[target.pbxNativeTarget.buildConfigurationList];
    const configurations = project.pbxXCBuildConfigurationSection();
    const host = project.getFirstTarget().firstTarget;
    const hostList = project.pbxXCConfigurationList()[host.buildConfigurationList];
    for (const reference of list.buildConfigurations) {
      const settings = configurations[reference.value].buildSettings;
      const hostReference = hostList.buildConfigurations.find((r) => r.comment === reference.comment);
      const hostSettings = configurations[hostReference.value].buildSettings;
      Object.assign(settings, {
        SWIFT_VERSION: '5.9', IPHONEOS_DEPLOYMENT_TARGET: '16.4', TARGETED_DEVICE_FAMILY: '1',
        CODE_SIGN_ENTITLEMENTS: `${targetName}/${targetName}.entitlements`,
        APPLICATION_EXTENSION_API_ONLY: 'YES', GENERATE_INFOPLIST_FILE: 'NO',
        CURRENT_PROJECT_VERSION: config.ios.buildNumber || '1', MARKETING_VERSION: config.version,
        CODE_SIGN_STYLE: 'Automatic',
      });
      if (hostSettings.DEVELOPMENT_TEAM) settings.DEVELOPMENT_TEAM = hostSettings.DEVELOPMENT_TEAM;
    }
    return mod;
  });
};
