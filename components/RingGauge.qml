import QtQuick
import QtQuick.Shapes
import qs

Item
{
    id: root
    property real value: 0              // 0–100
    property color color: Theme.ok
    property real thickness: 2

    // Square, just big enough for the text inside
    implicitWidth: label.implicitWidth + Theme.unit * 1.5
    implicitHeight: implicitWidth

    Shape
    {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer     // smooth edges

        // Background ring: the full circle, dim
        ShapePath
        {
            fillColor: "transparent"
            strokeColor: Theme.line
            strokeWidth: root.thickness

            PathAngleArc
            {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: root.width / 2 - root.thickness
                radiusY: radiusX
                startAngle: 0
                sweepAngle: 360
            }
        }

        // Value ring: starts at the top, goes clockwise
        ShapePath
        {
            fillColor: "transparent"
            strokeColor: root.color
            strokeWidth: root.thickness

            PathAngleArc
            {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: root.width / 2 - root.thickness
                radiusY: radiusX
                startAngle: -90                  // 0 is "3 o'clock", -90 is the top
                sweepAngle: root.value * 3.6     // 100% × 3.6 = 360°
            }
        }
    }

    Text
    {
        id: label
        anchors.centerIn: parent
        text: String(Math.round(root.value)).padStart(3, "0")
        color: root.color
        font.family: Theme.font
        font.pixelSize: Theme.fontSize - 3
    }
}
