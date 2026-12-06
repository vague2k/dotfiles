//@ pragma IconTheme hicolor
import Quickshell
import "bar"
import "launcher"
import "audio"
import "bluetooth"
import "wallpaper"
import "notifications"
import "polkit"

ShellRoot {
    Bar {}

    AppLauncher {}

    AudioPanel {}

    BluetoothPanel {}

    WallpaperManager {}

    NotificationPopup {}

    PolkitPanel {}
}
