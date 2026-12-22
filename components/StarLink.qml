import QtQuick

// The line between two stars, from `from` to `to`, kept `gap` px clear of
// each.
Rectangle {
    property point from
    property point to
    property real gap: 6
    readonly property real dx: to.x - from.x
    readonly property real dy: to.y - from.y
    readonly property real distance: Math.sqrt(dx * dx + dy * dy)

    visible: distance > gap * 2
    x: from.x + dx / 2 - width / 2
    y: from.y + dy / 2 - height / 2
    width: Math.max(0, distance - gap * 2)
    height: 1
    rotation: Math.atan2(dy, dx) * 180 / Math.PI
    antialiasing: true
}
