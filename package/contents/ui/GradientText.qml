import QtQuick 2.15
import QtQuick.Effects

Item {
    id: root

    property string text
    property alias font: label.font
    property alias horizontalAlignment: label.horizontalAlignment
    property alias verticalAlignment: label.verticalAlignment
    property color color: "#FFFFFF"
    property bool gradientEnabled: true
    property color gradientStartColor: color
    property color gradientEndColor: "#4D96FF"
    property bool autoColors: false
    property url wallpaperSource: ""

    readonly property color effectiveGradientStartColor: autoColors && wallpaperPalette.valid
        ? wallpaperPalette.colorA : gradientStartColor
    readonly property color effectiveGradientEndColor: autoColors && wallpaperPalette.valid
        ? wallpaperPalette.colorB : gradientEndColor

    implicitWidth: label.implicitWidth
    implicitHeight: label.implicitHeight

    WallpaperPalette {
        id: wallpaperPalette
        active: root.gradientEnabled && root.autoColors
        source: root.wallpaperSource
    }

    // The text itself doubles as the mask for the gradient. It stays visible
    // so the label still looks correct if shader effects are unavailable.
    Text {
        id: label
        anchors.fill: parent
        text: root.text
        color: root.color
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        layer.enabled: root.gradientEnabled
        layer.smooth: true
    }

    // Hidden gradient source used by the effect.
    Rectangle {
        id: gradientSource
        anchors.fill: parent
        visible: false
        layer.enabled: true
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: root.effectiveGradientStartColor }
            GradientStop { position: 1.0; color: root.effectiveGradientEndColor }
        }
    }

    // Masks the gradient with the text shape.
    MultiEffect {
        anchors.fill: parent
        visible: root.gradientEnabled
        source: gradientSource
        maskEnabled: true
        maskSource: label
        autoPaddingEnabled: false
    }
}
