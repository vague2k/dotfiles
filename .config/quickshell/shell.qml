//@ pragma IconTheme hicolor
import Quickshell
import "bar"
import "launcher"
import "audio"
import "bluetooth"
import "wallpaper"
import "notifications"
import "polkit"
import "switcher"

ShellRoot {
    Bar {}

    AppLauncher {}

    AudioPanel {}

    BluetoothPanel {}

    WallpaperManager {}

    NotificationPopup {}

    PolkitPanel {}

    Switcher {}
}
