pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// colors come from the palette set.sh generates from the wallpaper
Singleton {
    id: root

    readonly property string stateDir: Quickshell.env("HOME") + "/.local/state/theme"
    // picker labels. set.sh takes the kebab-case form: "M3 Tonal Spot" -> "m3-tonal-spot"
    readonly property var schemes: ["M3 Tonal Spot", "M3 Content", "M3 Fruit Salad", "M3 Rainbow", "M3 Monochrome"]

    property string wallpaper: ""
    // image awww was last told to show
    property string shown: ""
    property string scheme: "m3-content"
    property bool busy: false
    property string error: ""
    property var palette: ({})

    function schemeValue(label) {
        return label.toLowerCase().replace(/ /g, "-");
    }

    // set the wallpaper and regenerate every theme from it
    function apply(path, scheme) {
        if (!path) {
            error = "Select a wallpaper first";
            return;
        }
        if (busy)
            return;
        busy = true;
        error = "";
        // show the image now instead of after the theme is generated
        show(path);
        generate.exec(["sh", stateDir + "/set.sh", path, scheme]);
    }

    function show(path) {
        if (!path || path === shown)
            return;
        shown = path;
        awww.exec(["awww", "img", path, "--transition-type", "fade", "--transition-pos", "center", "--transition-duration", "0.5"]);
    }

    // also covers startup and changes made outside the shell
    onWallpaperChanged: show(wallpaper)

    // stderr from awww or set.sh, if any, becomes the error
    function reportError(text) {
        if (text.trim())
            error = text.trim();
    }

    // set.sh truncates its json files then writes them, so a read can land on
    // the empty file: skip those, the write that follows fires another load.
    // a bad file shows invalidError until the next good read.
    function readJson(file, invalidError, handle) {
        const text = file.text();
        if (!text.trim())
            return;
        try {
            handle(JSON.parse(text));
            if (error === invalidError)
                error = "";
        } catch (e) {
            error = invalidError;
        }
    }

    Process {
        id: awww
        stderr: StdioCollector {
            onStreamFinished: root.reportError(text)
        }
    }

    Process {
        id: generate
        stderr: StdioCollector {
            onStreamFinished: root.reportError(text)
        }
        onExited: code => {
            root.busy = false;
            if (code !== 0 && !root.error)
                root.error = "Could not apply wallpaper theme";
        }
    }

    FileView {
        path: root.stateDir + "/wallpaper.json"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.readJson(this, "Invalid wallpaper settings", settings => {
            root.wallpaper = settings.wallpaper ?? "";
            root.scheme = settings.scheme ?? root.scheme;
        })
    }

    FileView {
        path: root.stateDir + "/wallpaper-theme.json"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.readJson(this, "Invalid wallpaper palette", tokens => {
            if (tokens.bgBase && tokens.textPrimary && tokens.accentPrimary)
                root.palette = tokens;
        })
    }

    // load the outline font by path. the -200, -300 and -filled files share the
    // "tabler-icons" family name, and a lookup by name can pick one of those
    FontLoader {
        id: tablerIcons
        source: "file:///usr/share/fonts/TTF/tabler-icons.ttf"
    }

    readonly property string fontFamily: "Iosevka Nerd Font Mono"
    readonly property string iconFont: tablerIcons.name
    readonly property int fontSize: 14
    readonly property int iconSize: 20
    // icons inside panels and icon buttons
    readonly property int smallIconSize: 18
    // buttons, inputs, selectors, badges and taskbar tabs
    readonly property int controlHeight: 28
    readonly property int spacing: 4
    readonly property int sectionSpacing: 8
    readonly property int panelPadding: 12
    readonly property int barInset: 2

    readonly property color bgBase: palette.bgBase || "#1c222b"
    readonly property color bgHover: palette.bgHover || "#344052"
    readonly property color bgBorder: palette.bgBorder || "#596575"
    readonly property color bgBorderStrong: palette.bgBorderStrong || "#6f9fd7"
    readonly property color textPrimary: palette.textPrimary || "#e8edf5"
    readonly property color textSecondary: palette.textSecondary || "#aeb6c2"
    readonly property color textMuted: palette.textMuted || "#596575"
    readonly property color accentPrimary: palette.accentPrimary || "#73a5e2"
    readonly property color accentRed: palette.accentRed || "#f7768e"
}
