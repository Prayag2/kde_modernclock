import QtQuick
import org.kde.plasma.components as PlasmaComponents

PlasmaComponents.Label {
    id: label

    property string weekday
    property bool useTurkishMarks
    // Anurati supplies the base capitals. Draw the Turkish marks separately
    // so that accented letters keep the same strokes and spacing.
    readonly property var baseLetters: ({ "Ç": "C", "Ş": "S", "İ": "I" })
    text: useTurkishMarks ? weekday.replace(/[ÇŞİ]/g, letter => baseLetters[letter]) : weekday
    Accessible.name: weekday

    FontMetrics {
        id: metrics
        font: label.font
    }

    Repeater {
        model: label.useTurkishMarks ? label.weekday.length : 0
        delegate: Item {
            required property int index
            readonly property string character: label.weekday.charAt(index)
            readonly property rect ink: metrics.tightBoundingRect(label.text.charAt(index))
            visible: character in label.baseLetters
            x: label.leftPadding + metrics.advanceWidth(label.text.slice(0, index)) + ink.x + ink.width / 2
            y: label.baselineOffset
            Rectangle {
                visible: parent.character === "İ"
                width: Math.max(1, label.font.pixelSize * 0.09)
                height: width
                radius: width / 2
                x: -width / 2
                y: parent.ink.y - height * 1.45
                color: label.color
            }
            Text {
                visible: parent.character === "Ç" || parent.character === "Ş"
                text: "¸"
                font.family: "sans-serif"
                font.pixelSize: label.font.pixelSize * 0.72
                color: label.color
                x: -width / 2
                y: parent.ink.y + parent.ink.height - baselineOffset
            }
        }
    }
}
