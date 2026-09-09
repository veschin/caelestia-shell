import QtQuick
import Caelestia.Config
import qs.services

StyledText {
    property real fill
    property int grade: Colours.light ? 0 : -25
    property font fontStyle: Tokens.font.icon.small

    // fork contract: bind font sub-properties individually so instances that
    // override e.g. font.pointSize keep the Material Symbols family and axes
    readonly property font iconFont: Tokens.font.icon.size(fontStyle.pointSize).weight(fontStyle.weight).vaxes(fontStyle.variableAxes).fill(fill.toFixed(1)).grade(grade).build()

    font.family: iconFont.family
    font.pointSize: iconFont.pointSize
    font.weight: iconFont.weight
    font.variableAxes: iconFont.variableAxes
}
