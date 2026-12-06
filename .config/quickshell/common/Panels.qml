pragma Singleton

import Quickshell
import QtQuick

// name of the open popup panel, "" when none. only one is open at a time.
Singleton {
    property string open: ""

    function toggle(name) {
        open = open === name ? "" : name;
    }
}
