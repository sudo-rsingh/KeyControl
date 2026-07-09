import QtQuick
import qs.Common
import qs.Widgets
import qs.Modules.Plugins

PluginComponent {
    id: root

    // Resolved via PATH: ~/.local/bin (manual install) or /usr/bin (package).
    readonly property string fireflyCmd: "firefly-rgb"
    readonly property var effectNames: ["static", "breathe", "fade", "getting_off", "little_stars", "laser", "wave", "neon", "raindrop", "ripple", "wave2", "swirl"]
    readonly property var effectLabels: ["Static", "Breathe", "Fade", "Fade Out", "Stars", "Laser", "Wave", "Neon", "Raindrop", "Ripple", "Wave 2", "Swirl"]
    readonly property var swatches: ["#ff0000", "#ff8800", "#ffff00", "#00ff00", "#00ffcc", "#00aaff", "#0000ff", "#8800ff", "#ff00ff", "#ffffff"]

    property string effect: pluginData.effect || "wave"
    property string kbColor: pluginData.kbColor || "#00ffcc"
    property bool cycle: pluginData.cycle ?? true
    property int speed: pluginData.speed || 6
    property int brightness: pluginData.brightness ?? 63

    function saveState() {
        if (!pluginService)
            return;
        pluginService.savePluginData("keyboardRgb", "effect", effect);
        pluginService.savePluginData("keyboardRgb", "kbColor", kbColor);
        pluginService.savePluginData("keyboardRgb", "cycle", cycle);
        pluginService.savePluginData("keyboardRgb", "speed", speed);
        pluginService.savePluginData("keyboardRgb", "brightness", brightness);
    }

    function apply() {
        const args = [fireflyCmd, effect, "--speed", String(speed), "--brightness", String(brightness)];
        if (cycle) {
            args.push("--ci", "7");
        } else {
            args.push("--color", kbColor);
        }
        Proc.runCommand("keyboardRgb.apply", args, (stdout, exitCode) => {
            if (exitCode !== 0)
                console.warn("keyboardRgb: firefly-rgb failed:", stdout);
        }, 200);
        saveState();
    }

    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingXS

            DankIcon {
                name: "keyboard"
                color: Theme.surfaceText
                size: root.iconSize
                anchors.verticalCenter: parent.verticalCenter
            }

            Rectangle {
                width: 10
                height: 10
                radius: 5
                anchors.verticalCenter: parent.verticalCenter
                color: root.cycle ? "transparent" : root.kbColor
                border.width: 0
                gradient: root.cycle ? rainbowGradient : null

                Gradient {
                    id: rainbowGradient
                    GradientStop { position: 0.0; color: "#ff0000" }
                    GradientStop { position: 0.35; color: "#00ff00" }
                    GradientStop { position: 0.7; color: "#0088ff" }
                    GradientStop { position: 1.0; color: "#ff00ff" }
                }
            }
        }
    }

    verticalBarPill: Component {
        Column {
            spacing: Theme.spacingXS

            DankIcon {
                name: "keyboard"
                color: Theme.surfaceText
                size: root.iconSize
                anchors.horizontalCenter: parent.horizontalCenter
            }

            Rectangle {
                width: 10
                height: 10
                radius: 5
                anchors.horizontalCenter: parent.horizontalCenter
                color: root.cycle ? Theme.primary : root.kbColor
            }
        }
    }

    popoutContent: Component {
        PopoutComponent {
            headerText: "Keyboard RGB"
            showCloseButton: true

            Column {
                width: parent.width
                spacing: Theme.spacingM

                StyledText {
                    text: "Effect"
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.Medium
                    color: Theme.surfaceVariantText
                }

                Flow {
                    width: parent.width
                    spacing: Theme.spacingXS

                    Repeater {
                        model: root.effectLabels

                        StyledRect {
                            required property var modelData
                            required property int index
                            readonly property bool selected: root.effect === root.effectNames[index]

                            width: chipText.implicitWidth + Theme.spacingM * 2
                            height: 30
                            radius: Theme.cornerRadius
                            color: selected ? Theme.primary : Theme.surfaceContainerHigh

                            StyledText {
                                id: chipText
                                anchors.centerIn: parent
                                text: parent.modelData
                                font.pixelSize: Theme.fontSizeSmall
                                color: parent.selected ? Theme.primaryText : Theme.surfaceText
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.effect = root.effectNames[parent.index];
                                    root.apply();
                                }
                            }
                        }
                    }
                }

                StyledText {
                    text: "Color"
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.Medium
                    color: Theme.surfaceVariantText
                }

                Flow {
                    width: parent.width
                    spacing: Theme.spacingS

                    Rectangle {
                        width: 60
                        height: 26
                        radius: 13
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: "#ff0000" }
                            GradientStop { position: 0.25; color: "#ffff00" }
                            GradientStop { position: 0.5; color: "#00ff00" }
                            GradientStop { position: 0.75; color: "#00aaff" }
                            GradientStop { position: 1.0; color: "#ff00ff" }
                        }
                        border.width: root.cycle ? 3 : 0
                        border.color: Theme.primary

                        StyledText {
                            anchors.centerIn: parent
                            text: "cycle"
                            font.pixelSize: Theme.fontSizeSmall
                            font.weight: Font.Bold
                            color: "#000000"
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.cycle = true;
                                root.apply();
                            }
                        }
                    }

                    Repeater {
                        model: root.swatches

                        Rectangle {
                            required property var modelData
                            readonly property bool selected: !root.cycle && root.kbColor === modelData

                            width: 26
                            height: 26
                            radius: 13
                            color: modelData
                            border.width: selected ? 3 : 1
                            border.color: selected ? Theme.primary : Theme.outline

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.cycle = false;
                                    root.kbColor = parent.modelData;
                                    root.apply();
                                }
                            }
                        }
                    }
                }

                DankSlider {
                    width: parent.width
                    value: root.brightness
                    minimum: 0
                    maximum: 63
                    unit: ""
                    leftIcon: "brightness_low"
                    rightIcon: "brightness_high"
                    onSliderValueChanged: newValue => {
                        root.brightness = newValue;
                        root.apply();
                    }
                }

                DankSlider {
                    width: parent.width
                    value: root.speed
                    minimum: 1
                    maximum: 7
                    unit: ""
                    leftIcon: "speed"
                    rightIcon: "bolt"
                    onSliderValueChanged: newValue => {
                        root.speed = newValue;
                        root.apply();
                    }
                }
            }
        }
    }

    popoutWidth: 380
    popoutHeight: 470
}
