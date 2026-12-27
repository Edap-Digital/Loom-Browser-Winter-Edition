#!/usr/bin/env python3
"""
Loom Browser — Winter Edition Cross-Platform omni.ja Patcher (Linux / macOS / Windows)
by Edap Digital

Applies all Loom Winter Edition UI files, branding PNGs/SVGs, default winter prefs,
RemotePageAccessManager allowlists, and AsyncPrefs allowlists directly into
uncompressed (ZIP_STORED) omni.ja and browser/omni.ja archives.
"""

from __future__ import annotations

import argparse
import os
import sys
import time
import zipfile
from pathlib import Path

OVERLAY_TO_BROWSER_OMNI = {
    "browser/base/content/loom-experience.js": "chrome/browser/content/browser/loom-experience.js",
    "browser/base/content/loom-i18n.mjs": "chrome/browser/content/browser/loom-i18n.mjs",
    "browser/base/content/loom-shortcuts.mjs": "chrome/browser/content/browser/loom-shortcuts.mjs",
    "browser/base/content/loom-newtab.js": "chrome/browser/content/browser/loom-newtab.js",
    "browser/base/content/loom-page-features-parent.mjs": "chrome/browser/content/browser/loom-page-features-parent.mjs",
    "browser/base/content/loom-page-features-child.mjs": "chrome/browser/content/browser/loom-page-features-child.mjs",
    "browser/branding/unofficial/content/about-logo.svg": "chrome/browser/content/branding/about-logo.svg",
    "browser/branding/unofficial/content/about-logo.png": "chrome/browser/content/branding/about-logo.png",
    "browser/branding/unofficial/content/about-logo@2x.png": "chrome/browser/content/branding/about-logo@2x.png",
    "browser/branding/unofficial/content/icon16.png": "chrome/browser/content/branding/icon16.png",
    "browser/branding/unofficial/content/icon32.png": "chrome/browser/content/branding/icon32.png",
    "browser/branding/unofficial/content/icon48.png": "chrome/browser/content/branding/icon48.png",
    "browser/branding/unofficial/content/icon64.png": "chrome/browser/content/branding/icon64.png",
    "browser/branding/unofficial/content/icon128.png": "chrome/browser/content/branding/icon128.png",
    "browser/branding/unofficial/loom.ico": "chrome/browser/content/branding/document.ico",
    "browser/components/preferences/loom-studio.mjs": "chrome/browser/content/browser/preferences/loom-studio.mjs",
    "browser/themes/shared/loom-newtab.css": "chrome/browser/skin/classic/browser/loom-newtab.css",
    "browser/themes/shared/loom-preferences.css": "chrome/browser/skin/classic/browser/loom-preferences.css",
    "browser/themes/shared/loom-ui.css": "chrome/browser/skin/classic/browser/loom-ui.css",
}


def update_omni_ja(omni_path: Path, replacements: dict[str, bytes]) -> int:
    if not omni_path.is_file():
        raise FileNotFoundError(f"omni.ja not found: {omni_path}")
    if not replacements:
        return 0
    tmp_path = omni_path.with_suffix(".ja.tmp")
    now = time.localtime()[:6]
    written = 0
    try:
        with zipfile.ZipFile(omni_path, "r") as zin, zipfile.ZipFile(
            tmp_path, "w", compression=zipfile.ZIP_STORED
        ) as zout:
            replace_keys = set(replacements.keys())
            for item in zin.infolist():
                if item.filename in replace_keys:
                    continue
                data = zin.read(item.filename)
                zinfo = zipfile.ZipInfo(item.filename, date_time=item.date_time)
                zinfo.compress_type = zipfile.ZIP_STORED
                zinfo.external_attr = item.external_attr
                zout.writestr(zinfo, data, compress_type=zipfile.ZIP_STORED)

            for name, data in sorted(replacements.items()):
                zinfo = zipfile.ZipInfo(name, date_time=now)
                zinfo.compress_type = zipfile.ZIP_STORED
                zout.writestr(zinfo, data, compress_type=zipfile.ZIP_STORED)
                written += 1
        os.replace(tmp_path, omni_path)
    finally:
        if tmp_path.exists():
            try:
                tmp_path.unlink()
            except OSError:
                pass
    return written


def main() -> int:
    ap = argparse.ArgumentParser(description="Patch Loom Browser installation with Winter Edition.")
    ap.add_argument("--target", required=True, help="App resources directory containing omni.ja and browser/omni.ja")
    ap.add_argument("--overlay", required=True, help="Winter Edition overlay/ directory")
    args = ap.parse_args()

    target = Path(args.target).resolve()
    overlay = Path(args.overlay).resolve()
    gre_omni = target / "omni.ja"
    app_omni = target / "browser" / "omni.ja"

    if not gre_omni.is_file() or not app_omni.is_file():
        print(f"ERROR: omni.ja or browser/omni.ja not found under {target}", file=sys.stderr)
        return 1

    app_repl: dict[str, bytes] = {}
    gre_repl: dict[str, bytes] = {}

    for rel_src, zip_dst in OVERLAY_TO_BROWSER_OMNI.items():
        p = overlay / rel_src
        if p.is_file():
            app_repl[zip_dst] = p.read_bytes()

    # Patch defaults/preferences/firefox.js
    with zipfile.ZipFile(app_omni, "r") as z:
        ffjs = z.read("defaults/preferences/firefox.js").decode("utf-8")

    winter_prefs = [
        'pref("loom.ui.winterMode", true);',
        'pref("loom.winter.chromeMode", true);',
        'pref("loom.winter.ornaments", true);',
        'pref("loom.winter.ornamentStyle", "classic");',
        'pref("loom.winter.ornamentLength", "medium");',
        'pref("loom.winter.snowDensity", "normal");',
        'pref("loom.winter.snowAccumulation", "fast");',
        'pref("loom.winter.reindeer", true);',
        'pref("loom.winter.interactive", true);',
        'pref("loom.winter.aurora", true);',
        'pref("loom.winter.cursorTrail", true);',
        'pref("loom.winter.snowmanStyle", "classic");',
        'pref("browser.toolbars.bookmarks.visibility", "never");',
    ]
    missing_prefs = [line for line in winter_prefs if line not in ffjs]
    if missing_prefs:
        ffjs = ffjs.rstrip() + "\n\n// Loom Winter Edition defaults\n" + "\n".join(missing_prefs) + "\n"
        app_repl["defaults/preferences/firefox.js"] = ffjs.encode("utf-8")

    # Patch RemotePageAccessManager.sys.mjs & AsyncPrefs.sys.mjs
    with zipfile.ZipFile(gre_omni, "r") as z:
        rpam = z.read("modules/RemotePageAccessManager.sys.mjs").decode("utf-8")
        aprefs = z.read("modules/AsyncPrefs.sys.mjs").decode("utf-8")

    rpam_changed = False
    for bool_pref in [
        "loom.ui.winterMode",
        "loom.winter.ornaments",
        "loom.winter.reindeer",
        "loom.winter.interactive",
        "loom.winter.aurora",
        "loom.winter.cursorTrail",
    ]:
        if f'"{bool_pref}"' not in rpam:
            rpam = rpam.replace('"loom.features.spaces.enabled",', f'"{bool_pref}",\n        "loom.features.spaces.enabled",')
            rpam_changed = True

    for str_pref in [
        "loom.winter.snowDensity",
        "loom.winter.snowAccumulation",
        "loom.winter.ornamentStyle",
        "loom.winter.ornamentLength",
        "loom.winter.snowmanStyle",
    ]:
        if f'"{str_pref}"' not in rpam:
            rpam = rpam.replace('"loom.ui.locale",', f'"loom.ui.locale",\n        "{str_pref}",')
            rpam_changed = True

    if 'RPMSetPref: ["loom.newtab.quickLinks", "loom.newtab.scratchpad"],' in rpam:
        rpam = rpam.replace(
            'RPMSetPref: ["loom.newtab.quickLinks", "loom.newtab.scratchpad"],',
            'RPMSetPref: ["loom.newtab.quickLinks", "loom.newtab.scratchpad", "loom.ui.winterMode"],',
        )
        rpam_changed = True

    if rpam_changed:
        gre_repl["modules/RemotePageAccessManager.sys.mjs"] = rpam.encode("utf-8")

    if '"loom.ui.winterMode"' not in aprefs:
        aprefs = aprefs.replace('"loom.newtab.scratchpad",', '"loom.newtab.scratchpad",\n  "loom.ui.winterMode",', 1)
        gre_repl["modules/AsyncPrefs.sys.mjs"] = aprefs.encode("utf-8")

    n_gre = update_omni_ja(gre_omni, gre_repl)
    n_app = update_omni_ja(app_omni, app_repl)

    # Touch .purgecaches so Gecko reloads ES modules & CSS cleanly
    (target / ".purgecaches").touch()
    (target / "browser" / ".purgecaches").touch()

    print(f"[Loom Winter Edition] Patched omni.ja (+{n_gre}), browser/omni.ja (+{n_app}) in {target}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
