import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as Plasma5Support

// One-click sleep blocker for the system tray.
// Holds a systemd-logind "sleep" inhibitor via a transient user unit, so
// suspend/hibernate are refused while screen locking and DPMS keep working.
PlasmoidItem {
    id: root

    property bool sleepBlocked: false
    property bool busy: false
    readonly property string unit: "io.github.gmodulus.blocksleep"
    readonly property string checkCmd: "systemctl --user is-active " + root.unit

    readonly property url moonIcon: Qt.resolvedUrl("../icons/moon.svg")
    readonly property url moonBlockedIcon: Qt.resolvedUrl("../icons/moon-blocked.svg")

    Plasmoid.icon: root.sleepBlocked ? root.moonBlockedIcon : root.moonIcon
    // "Show when relevant" in the tray: only relevant while actually blocking.
    Plasmoid.status: root.sleepBlocked
        ? PlasmaCore.Types.ActiveStatus
        : PlasmaCore.Types.PassiveStatus
    toolTipMainText: root.busy
        ? "Working…"
        : (root.sleepBlocked ? "Sleep is blocked" : "Sleep is allowed")
    toolTipSubText: "Click to " + (root.sleepBlocked ? "allow sleep" : "block sleep")

    Timer {
        id: recheckTimer
        interval: 400
        repeat: false
        onTriggered: root.refresh()
    }

    Plasma5Support.DataSource {
        id: runner
        engine: "executable"
        connectedSources: []

        onNewData: (sourceName, data) => {
            disconnectSource(sourceName)

            if (sourceName === root.checkCmd) {
                const stdout = (data["stdout"] || "").toString().trim()
                root.sleepBlocked = (stdout === "active")
            } else {
                // A start/stop command just finished — systemd needs a moment.
                root.busy = false
                recheckTimer.restart()
            }
        }

        function run(cmd) {
            disconnectSource(cmd)
            connectSource(cmd)
        }
    }

    function refresh() {
        runner.run(root.checkCmd)
    }

    function setBlocked(block) {
        if (root.busy) {
            return
        }
        root.busy = true
        if (block) {
            runner.run(
                "systemd-run --user --unit=" + root.unit +
                " --collect --description='Block sleep (user toggle)' -- " +
                "/bin/sh \"$HOME/.local/share/plasma/plasmoids/" + root.unit +
                "/contents/scripts/blocksleep.sh\"")
        } else {
            runner.run("systemctl --user stop " + root.unit + ".service")
        }
    }

    function toggle() {
        setBlocked(!root.sleepBlocked)
    }

    Component.onCompleted: refresh()

    // Plain clickable icon — used on the panel; in the system tray grid a
    // click opens the popup below instead.
    component ToggleIcon: Item {
        implicitWidth: Kirigami.Units.iconSizes.medium
        implicitHeight: Kirigami.Units.iconSizes.medium

        Kirigami.Icon {
            anchors.centerIn: parent
            width: Kirigami.Units.iconSizes.medium
            height: width
            source: root.sleepBlocked ? root.moonBlockedIcon : root.moonIcon
            opacity: root.busy ? 0.4 : 1.0
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggle()
        }
    }

    compactRepresentation: ToggleIcon {}

    fullRepresentation: ColumnLayout {
        spacing: Kirigami.Units.smallSpacing

        RowLayout {
            Kirigami.Icon {
                source: root.sleepBlocked ? root.moonBlockedIcon : root.moonIcon
                Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
            }
            Kirigami.Heading {
                level: 5
                text: root.sleepBlocked ? "Suspend and hibernation are blocked" : "Suspend and hibernation are allowed"
            }
        }

        PlasmaComponents3.Switch {
            checked: root.sleepBlocked
            enabled: !root.busy
            text: "Block sleep"
            onToggled: root.setBlocked(checked)
        }

        Text {
            color: Kirigami.Theme.disabledTextColor
            wrapMode: Text.WordWrap
            Layout.maximumWidth: 300
            text: "Screen locking and display blanking are unaffected."
        }
    }
}
