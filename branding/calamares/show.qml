import QtQuick
import calamares.slideshow

Presentation {
    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#111827"
            Column {
                anchors.centerIn: parent
                spacing: 18
                Image {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 112
                    height: 112
                    source: "ferrivex.svg"
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Ferrivex OS"
                    font.pixelSize: 36
                    color: "#FFFFFF"
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Built for performance. Designed for the future."
                    font.pixelSize: 16
                    color: "#55E6CD"
                }
            }
        }
    }
}
