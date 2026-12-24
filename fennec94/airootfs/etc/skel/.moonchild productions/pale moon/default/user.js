// Fennec 94 Pale Moon user.js
// Disable automatic updates and telemetry

// Disable application auto-updates
user_pref("app.update.enabled", false);
user_pref("app.update.auto", false);
user_pref("app.update.silent", false);
user_pref("app.update.checkInstallTime", false);
user_pref("app.update.service.enabled", false);
user_pref("app.update.url", "");

// Disable extension and search engine auto-updates
user_pref("extensions.update.enabled", false);
user_pref("extensions.update.autoUpdateDefault", false);
user_pref("browser.search.update", false);
user_pref("extensions.getAddons.cache.enabled", false);

// Disable telemetry, health reports, crash reports, and beacons
user_pref("toolkit.telemetry.enabled", false);
user_pref("toolkit.telemetry.unified", false);
user_pref("toolkit.telemetry.archive.enabled", false);
user_pref("toolkit.telemetry.rejected", true);
user_pref("toolkit.telemetry.prompted", 2);
user_pref("toolkit.telemetry.server", "");
user_pref("datareporting.healthreport.uploadEnabled", false);
user_pref("datareporting.healthreport.service.enabled", false);
user_pref("datareporting.policy.dataSubmissionEnabled", false);
user_pref("breakpad.reportURL", "");
user_pref("browser.crashReports.unsubmittedCheck.enabled", false);
user_pref("beacon.enabled", false);
user_pref("browser.send_pings", false);
user_pref("experiments.enabled", false);
user_pref("experiments.supported", false);

// Set Pale Moon as default browser without nagging
user_pref("browser.shell.checkDefaultBrowser", false);
