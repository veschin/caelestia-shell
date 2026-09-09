pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import qs.services

Text {
    id: root

    property bool animate: false

    renderType: Text.NativeRendering
    textFormat: Text.PlainText
    color: Colours.palette.m3onSurface
    // fork contract: bind font sub-properties individually so instances that
    // override e.g. font.pointSize keep the themed family and variable axes
    font.family: Tokens.font.body.small.family
    font.pointSize: Tokens.font.body.small.pointSize
    font.weight: Tokens.font.body.small.weight
    font.italic: Tokens.font.body.small.italic
    font.variableAxes: Tokens.font.body.small.variableAxes

    Behavior on color {
        CAnim {}
    }

    Behavior on text {
        enabled: root.animate

        SequentialAnimation {
            Anim {
                target: root
                property: "opacity"
                to: 0
                type: Anim.FastEffects
            }
            PropertyAction {}
            Anim {
                target: root
                property: "opacity"
                to: 1
                type: Anim.DefaultEffects
            }
        }
    }
}
